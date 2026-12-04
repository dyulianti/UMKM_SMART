<?php

declare(strict_types=1);

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

function paymentRespond(int $status, array $body): never
{
    http_response_code($status);
    echo json_encode($body, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

$configPath = __DIR__ . '/config.php';
if (!is_file($configPath)) {
    paymentRespond(500, ['error' => 'Konfigurasi server PHP belum tersedia.']);
}
$config = require $configPath;
$serverKey = $config['midtrans_server_key'] ?? '';
if (!is_string($serverKey) || $serverKey === '' || str_starts_with($serverKey, 'GANTI_')) {
    paymentRespond(503, ['error' => 'Server key Midtrans belum dikonfigurasi.']);
}

try {
    $pdo = new PDO(
        $config['database_dsn'],
        $config['database_user'],
        $config['database_password'],
        [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
        ],
    );

    if (isset($_GET['notification'])) {
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            paymentRespond(405, ['error' => 'Webhook hanya menerima POST.']);
        }
        $notification = json_decode(file_get_contents('php://input') ?: '', true, 512, JSON_THROW_ON_ERROR);
        $orderId = $notification['order_id'] ?? '';
        $statusCode = $notification['status_code'] ?? '';
        $grossAmount = $notification['gross_amount'] ?? '';
        $signature = $notification['signature_key'] ?? '';
        if (!is_string($orderId) || !is_string($signature)
            || !is_scalar($statusCode) || !is_scalar($grossAmount)) {
            paymentRespond(400, ['error' => 'Notifikasi Midtrans tidak lengkap.']);
        }
        $expectedSignature = hash('sha512', $orderId . $statusCode . $grossAmount . $serverKey);
        if (!hash_equals($expectedSignature, $signature)) {
            paymentRespond(401, ['error' => 'Tanda tangan notifikasi Midtrans tidak valid.']);
        }

        $pdo->beginTransaction();
        $find = $pdo->prepare('SELECT * FROM payment_transactions WHERE order_id = :order_id FOR UPDATE');
        $find->execute([':order_id' => $orderId]);
        $payment = $find->fetch();
        if ($payment === false || number_format((int) $payment['amount'], 2, '.', '') !== (string) $grossAmount) {
            $pdo->rollBack();
            paymentRespond(404, ['error' => 'Transaksi tidak ditemukan atau nominal tidak cocok.']);
        }

        $transactionStatus = $notification['transaction_status'] ?? '';
        $fraudStatus = $notification['fraud_status'] ?? '';
        $newStatus = match ($transactionStatus) {
            'settlement' => 'settlement',
            'capture' => $fraudStatus === 'accept' ? 'settlement' : 'pending',
            'expire' => 'expire',
            'cancel' => 'cancel',
            'deny' => 'deny',
            default => 'pending',
        };
        if ($payment['status'] === 'settlement') {
            $newStatus = 'settlement';
        } elseif (in_array($payment['status'], ['expire', 'cancel', 'deny', 'failed'], true)
            && $newStatus === 'pending') {
            $newStatus = $payment['status'];
        }
        $paymentType = is_string($notification['payment_type'] ?? null)
            ? $notification['payment_type']
            : '';
        $vaNumbers = $notification['va_numbers'] ?? [];
        if (is_array($vaNumbers)) {
            foreach ($vaNumbers as $vaNumber) {
                if (is_array($vaNumber) && ($vaNumber['bank'] ?? null) === 'bni') {
                    $paymentType = 'bni_va';
                    break;
                }
            }
        }

        if ($newStatus === 'settlement' && $payment['status'] !== 'settlement') {
            $state = $pdo->query('SELECT snapshot FROM business_state WHERE id = 1 FOR UPDATE')->fetch();
            if ($state === false) {
                throw new RuntimeException('Data usaha tidak ditemukan.');
            }
            $snapshot = json_decode($state['snapshot'], true, 512, JSON_THROW_ON_ERROR);
            $items = json_decode($payment['items'], true, 512, JSON_THROW_ON_ERROR);
            foreach ($items as $item) {
                $index = null;
                foreach ($snapshot['products'] as $candidateIndex => $product) {
                    if ($product['id'] === $item['productId']) {
                        $index = $candidateIndex;
                        break;
                    }
                }
                if ($index === null || $snapshot['products'][$index]['stock'] < $item['quantity']) {
                    throw new RuntimeException('Stok berubah sebelum pembayaran dikonfirmasi.');
                }
                $snapshot['products'][$index]['stock'] -= $item['quantity'];
            }

            $saleItems = array_map(
                static fn (array $item): array => [
                    'productId' => $item['productId'],
                    'name' => $item['name'],
                    'quantity' => $item['quantity'],
                    'price' => $item['price'],
                    'cost' => $item['cost'],
                ],
                $items,
            );
            $snapshot['sales'][] = [
                'id' => $orderId,
                'payment' => $paymentType,
                'date' => date(DATE_ATOM),
                'items' => $saleItems,
            ];
            $save = $pdo->prepare('UPDATE business_state SET snapshot = :snapshot WHERE id = 1');
            $save->execute([
                ':snapshot' => json_encode(
                    $snapshot,
                    JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR,
                ),
            ]);
        }

        $update = $pdo->prepare(
            'UPDATE payment_transactions SET status = :status, payment_type = :payment_type
             WHERE order_id = :order_id',
        );
        $update->execute([
            ':status' => $newStatus,
            ':payment_type' => $paymentType,
            ':order_id' => $orderId,
        ]);
        $pdo->commit();
        paymentRespond(200, ['received' => true]);
    }

    $authorization = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
    $configuredToken = $config['api_token'] ?? '';
    if (!is_string($configuredToken) || $configuredToken === ''
        || !preg_match('/^Bearer\s+(.+)$/i', $authorization, $matches)
        || !hash_equals($configuredToken, trim($matches[1]))) {
        paymentRespond(401, ['error' => 'API token tidak valid.']);
    }

    $action = $_GET['action'] ?? '';
    if ($action === 'history' && $_SERVER['REQUEST_METHOD'] === 'GET') {
        $rows = $pdo->query(
            'SELECT order_id, amount, status, payment_type, created_at
             FROM payment_transactions ORDER BY created_at DESC LIMIT 100',
        )->fetchAll();
        paymentRespond(200, ['payments' => array_map(
            static fn (array $row): array => [
                'order_id' => $row['order_id'],
                'amount' => (int) $row['amount'],
                'status' => $row['status'],
                'payment_type' => $row['payment_type'],
                'created_at' => date(DATE_ATOM, strtotime($row['created_at'])),
            ],
            $rows,
        )]);
    }

    if ($action === 'status' && $_SERVER['REQUEST_METHOD'] === 'GET') {
        $find = $pdo->prepare(
            'SELECT order_id, amount, status, payment_type, created_at
             FROM payment_transactions WHERE order_id = :order_id',
        );
        $find->execute([':order_id' => $_GET['order_id'] ?? '']);
        $row = $find->fetch();
        if ($row === false) {
            paymentRespond(404, ['error' => 'Transaksi pembayaran tidak ditemukan.']);
        }
        paymentRespond(200, [
            'order_id' => $row['order_id'],
            'amount' => (int) $row['amount'],
            'status' => $row['status'],
            'payment_type' => $row['payment_type'],
            'created_at' => date(DATE_ATOM, strtotime($row['created_at'])),
        ]);
    }

    if ($action !== 'create' || $_SERVER['REQUEST_METHOD'] !== 'POST') {
        paymentRespond(405, ['error' => 'Aksi pembayaran tidak didukung.']);
    }

    $body = json_decode(file_get_contents('php://input') ?: '', true, 512, JSON_THROW_ON_ERROR);
    $cart = $body['items'] ?? null;
    if (!is_array($cart) || $cart === [] || count($cart) > 50) {
        paymentRespond(400, ['error' => 'Daftar produk tidak valid.']);
    }

    $pdo->beginTransaction();
    $state = $pdo->query('SELECT snapshot FROM business_state WHERE id = 1 FOR UPDATE')->fetch();
    if ($state === false) {
        $pdo->rollBack();
        paymentRespond(409, ['error' => 'Hubungkan dan sinkronkan database usaha terlebih dahulu.']);
    }
    $snapshot = json_decode($state['snapshot'], true, 512, JSON_THROW_ON_ERROR);
    $reservedRows = $pdo->query(
        "SELECT items FROM payment_transactions
         WHERE status = 'pending' AND created_at >= DATE_SUB(NOW(), INTERVAL 30 MINUTE)",
    )->fetchAll();
    $reserved = [];
    foreach ($reservedRows as $row) {
        foreach (json_decode($row['items'], true, 512, JSON_THROW_ON_ERROR) as $reservedItem) {
            $id = $reservedItem['productId'];
            $reserved[$id] = ($reserved[$id] ?? 0) + $reservedItem['quantity'];
        }
    }

    $items = [];
    $amount = 0;
    $seenProducts = [];
    foreach ($cart as $cartItem) {
        $productId = $cartItem['productId'] ?? null;
        $quantity = $cartItem['quantity'] ?? null;
        if (!is_string($productId) || !is_int($quantity) || $quantity < 1) {
            $pdo->rollBack();
            paymentRespond(400, ['error' => 'Produk atau jumlah tidak valid.']);
        }
        if (isset($seenProducts[$productId])) {
            $pdo->rollBack();
            paymentRespond(400, ['error' => 'Setiap produk hanya boleh muncul satu kali.']);
        }
        $seenProducts[$productId] = true;
        $product = null;
        foreach ($snapshot['products'] as $candidate) {
            if ($candidate['id'] === $productId) {
                $product = $candidate;
                break;
            }
        }
        if ($product === null
            || $product['stock'] - ($reserved[$productId] ?? 0) < $quantity) {
            $pdo->rollBack();
            paymentRespond(409, ['error' => 'Produk tidak tersedia atau stok tidak mencukupi.']);
        }
        $items[] = [
            'productId' => $productId,
            'name' => $product['name'],
            'quantity' => $quantity,
            'price' => (int) $product['price'],
            'cost' => (int) $product['cost'],
        ];
        $amount += (int) $product['price'] * $quantity;
    }
    if ($amount < 1 || $amount > 1000000000) {
        $pdo->rollBack();
        paymentRespond(400, ['error' => 'Total pembayaran di luar batas yang didukung.']);
    }

    $orderId = 'PAY-' . date('YmdHis') . '-' . bin2hex(random_bytes(6));
    $save = $pdo->prepare(
        'INSERT INTO payment_transactions (order_id, amount, status, items, redirect_url)
         VALUES (:order_id, :amount, :status, :items, :redirect_url)',
    );
    $save->execute([
        ':order_id' => $orderId,
        ':amount' => $amount,
        ':status' => 'pending',
        ':items' => json_encode($items, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR),
        ':redirect_url' => '',
    ]);
    $pdo->commit();

    $production = ($config['midtrans_is_production'] ?? false) === true;
    $midtransUrl = $production
        ? 'https://app.midtrans.com/snap/v1/transactions'
        : 'https://app.sandbox.midtrans.com/snap/v1/transactions';
    $payload = [
        'transaction_details' => ['order_id' => $orderId, 'gross_amount' => $amount],
        'item_details' => array_map(
            static fn (array $item): array => [
                'id' => $item['productId'],
                'price' => $item['price'],
                'quantity' => $item['quantity'],
                'name' => substr($item['name'], 0, 50),
            ],
            $items,
        ),
        'enabled_payments' => ['bni_va'],
        'expiry' => ['unit' => 'minute', 'duration' => 30],
    ];
    $curl = curl_init($midtransUrl);
    curl_setopt_array($curl, [
        CURLOPT_POST => true,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_HTTPHEADER => [
            'Accept: application/json',
            'Content-Type: application/json',
            'Authorization: Basic ' . base64_encode($serverKey . ':'),
        ],
        CURLOPT_POSTFIELDS => json_encode($payload, JSON_THROW_ON_ERROR),
        CURLOPT_TIMEOUT => 20,
    ]);
    $response = curl_exec($curl);
    $httpStatus = (int) curl_getinfo($curl, CURLINFO_HTTP_CODE);
    $curlError = curl_error($curl);
    curl_close($curl);
    if ($response === false || $httpStatus < 200 || $httpStatus >= 300) {
        $failed = $pdo->prepare("UPDATE payment_transactions SET status = 'failed' WHERE order_id = :order_id");
        $failed->execute([':order_id' => $orderId]);
        error_log('Midtrans Snap request failed: ' . $curlError . ' HTTP ' . $httpStatus);
        paymentRespond(502, ['error' => 'Midtrans tidak dapat membuat halaman pembayaran.']);
    }

    $snap = json_decode($response, true, 512, JSON_THROW_ON_ERROR);
    if (!is_string($snap['redirect_url'] ?? null) || !is_string($snap['token'] ?? null)) {
        $failed = $pdo->prepare("UPDATE payment_transactions SET status = 'failed' WHERE order_id = :order_id");
        $failed->execute([':order_id' => $orderId]);
        paymentRespond(502, ['error' => 'Respons Midtrans tidak lengkap.']);
    }
    $update = $pdo->prepare(
        'UPDATE payment_transactions SET snap_token = :token, redirect_url = :url
         WHERE order_id = :order_id',
    );
    $update->execute([
        ':token' => $snap['token'],
        ':url' => $snap['redirect_url'],
        ':order_id' => $orderId,
    ]);
    paymentRespond(201, ['order_id' => $orderId, 'redirect_url' => $snap['redirect_url']]);
} catch (JsonException $error) {
    paymentRespond(400, ['error' => 'JSON request tidak valid.']);
} catch (Throwable $error) {
    if (isset($pdo) && $pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log((string) $error);
    paymentRespond(500, ['error' => 'Server pembayaran gagal memproses permintaan.']);
}
