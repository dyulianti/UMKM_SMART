<?php

declare(strict_types=1);

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, PUT, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

function respond(int $status, array $body): never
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
    respond(500, ['error' => 'Salin config.example.php menjadi config.php dan atur kredensial database.']);
}

$config = require $configPath;
$configuredToken = $config['api_token'] ?? '';
if (!is_string($configuredToken) || $configuredToken === '' || $configuredToken === 'GANTI_DENGAN_TOKEN_ACAK_PANJANG') {
    respond(500, ['error' => 'API token belum dikonfigurasi di config.php.']);
}

$authorization = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
if (!preg_match('/^Bearer\s+(.+)$/i', $authorization, $matches)
    || !hash_equals($configuredToken, trim($matches[1]))) {
    respond(401, ['error' => 'API token tidak valid.']);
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

    if ($_SERVER['REQUEST_METHOD'] === 'GET') {
        $row = $pdo->query('SELECT snapshot FROM business_state WHERE id = 1')->fetch();
        $snapshot = $row === false ? null : json_decode($row['snapshot'], true, 512, JSON_THROW_ON_ERROR);
        respond(200, ['snapshot' => $snapshot]);
    }

    if ($_SERVER['REQUEST_METHOD'] !== 'PUT') {
        respond(405, ['error' => 'Metode HTTP tidak didukung.']);
    }

    $rawBody = file_get_contents('php://input');
    if ($rawBody === false || strlen($rawBody) > 5_000_000) {
        respond(413, ['error' => 'Ukuran data tidak valid atau melebihi 5 MB.']);
    }

    $body = json_decode($rawBody, true, 512, JSON_THROW_ON_ERROR);
    $snapshot = $body['snapshot'] ?? null;
    if (!is_array($snapshot)
        || !isset($snapshot['profile'], $snapshot['products'], $snapshot['sales'], $snapshot['expenses'])
        || !is_array($snapshot['profile'])
        || !is_array($snapshot['products'])
        || !is_array($snapshot['sales'])
        || !is_array($snapshot['expenses'])) {
        respond(400, ['error' => 'Format snapshot tidak lengkap atau tidak valid.']);
    }

    $statement = $pdo->prepare(
        'INSERT INTO business_state (id, snapshot) VALUES (1, :snapshot)
         ON DUPLICATE KEY UPDATE snapshot = VALUES(snapshot)',
    );
    $statement->execute([
        ':snapshot' => json_encode(
            $snapshot,
            JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR,
        ),
    ]);

    respond(200, ['saved' => true]);
} catch (JsonException $error) {
    respond(400, ['error' => 'JSON request tidak valid.']);
} catch (Throwable $error) {
    error_log((string) $error);
    respond(500, ['error' => 'Server database gagal memproses permintaan.']);
}
