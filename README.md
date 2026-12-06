# UMKM assistant

Versi 2.0.3 memakai ikon toko dengan panah pertumbuhan. Setelah mendaftar atau
masuk, sesi tersimpan di perangkat dan dipulihkan saat aplikasi dibuka ulang.
Kata sandi asli tidak disimpan dalam snapshot lokal. Pilih Ganti akun untuk
mengakhiri sesi; menghapus data aplikasi juga menghapus sesi lokal. Nama paket
Android dan kunci penyimpanan tetap sama agar pembaruan APK mempertahankan data.

Asisten UMKM dengan desain Material 3, warna hijau hutan dan lime,
serta tata letak adaptif untuk ponsel dan layar lebar. Mendukung Android dan web.

## Menjalankan

```sh
flutter pub get
flutter run
```

Untuk membuka aplikasi di Chrome:

```sh
flutter run -d chrome --web-hostname 127.0.0.1 --web-port 51234
```

Data versi web disimpan di browser untuk alamat dan port tersebut.

## Unduh dan pasang di Android

Buat APK yang dapat dipasang di perangkat Android:

```sh
flutter build apk --release
```

APK tersedia di `build/app/outputs/flutter-apk/app-release.apk`. Salin file ke
ponsel Android, buka file tersebut, lalu izinkan pemasangan aplikasi dari sumber
ini jika diminta. APK rilis lokal ini ditandatangani dengan debug key untuk
pemasangan langsung; sebelum mengunggah ke Play Store, atur release signing key
pribadi di konfigurasi Android.

Aplikasi langsung membuka ruang demo Kafe Ayem. Untuk memulai data sendiri,
buka **Usaha → Mulai usaha sendiri**, isi identitas, lalu konfirmasikan penghapusan
data contoh. Penyimpanan lokal tersedia secara default; backend PHP/MySQL dapat
disambungkan dari halaman **Usaha**.

Pada pemasangan baru, daftarkan akun Pemilik dengan nama, email, username,
kata sandi, dan nama usaha. Pemilik dapat masuk menggunakan email atau username;
Kasir masuk menggunakan username dan kata sandi yang dibuat Pemilik melalui
**Kelola pengguna**. Untuk berganti dari akun Pemilik ke akun Kasir pada perangkat
yang sama, pilih **Ganti akun**, lalu masuk dengan kredensial Kasir. Sesi masuk
disimpan di perangkat agar aplikasi tetap membuka akun setelah dimulai ulang.
Kata sandi mentah tidak disimpan; aplikasi menyimpan hash lokal, sedangkan akun
Pemilik juga dapat memakai Firebase Authentication.

## Firebase Authentication dan Firestore (Android dan web)

Versi web memakai registrasi Firebase web tersendiri dalam project yang sama
dengan Android. Untuk menghubungkan akun lokal lama, buka versi terbaru pada
browser, alamat, dan port tempat akun dibuat, lalu keluar dan masuk kembali
dengan email serta kata sandi akun tersebut. Login lokal yang berhasil akan
mencoba mendaftarkan akun ke Firebase dan menyinkronkan data jika backend
PHP/MySQL tidak sedang digunakan. Pastikan tidak ada peringatan Firebase
sebelum mencoba login dengan email yang sama di Android. Jangan menghapus
penyimpanan browser sebelum akun dan data berhasil tersinkron.

Konfigurasi Android di `lib/firebase_options.dart` dan
`android/app/google-services.json` menunjuk project `umkm-smart-be572` dengan
package `com.example.umkm_smart_assistant`. `.firebaserc` memilih project yang
sama untuk Firebase CLI. Konfigurasi ini tidak mengaktifkan layanan di Console
secara otomatis.

Di Firebase Console, buka project tersebut lalu:

1. **Authentication → Sign-in method → Email/Password**: aktifkan Email/Password.
2. **Firestore Database → Create database**: buat database `(default)` jika belum
   tersedia, pilih lokasi yang sesuai (misalnya Jakarta `asia-southeast2`).
3. Di tab **Rules**, terapkan isi `firestore.rules`; jangan membuka akses publik.
4. Uji pendaftaran pemilik, simpan produk, tutup dan buka kembali aplikasi,
   lalu periksa dokumen `businesses/{uid}` beserta `snapshotChunks`.

Jika Authentication belum disiapkan atau jaringan tidak tersedia, pendaftaran
tetap dapat menyimpan akun lokal dengan pesan peringatan. Masuk kembali saat
layanan tersedia untuk mengaitkan akun. Pembacaan Firestore harus dikonfirmasi
server agar cache kosong saat offline tidak dianggap sebagai database kosong.
Operasi jaringan dibatasi waktu tunggunya.

Pesan **Data lokal belum bisa dibuka** berbeda dari kesalahan Firebase: snapshot
perangkat atau plugin penyimpanannya gagal dibaca. APK 2.0.1 menerima angka lama
yang tersimpan sebagai string atau angka desimal tanpa pecahan. Data yang benar-benar
tidak valid tetap dipertahankan dan penulisan ulang diblokir. Gunakan **Coba kembali**
terlebih dahulu. **Cadangkan & mulai ulang** hanya dilakukan setelah konfirmasi;
data asli disalin ke kunci cadangan lokal sebelum aplikasi dimulai kosong. Cadangan
belum memiliki fitur impor otomatis. Jangan uninstall atau hapus data aplikasi
jika masih memerlukan data lama.

Konfigurasi Android berada di `android/app/google-services.json` dan harus
berasal dari project Firebase yang sama dengan aplikasi
`com.example.umkm_smart_assistant`. Aktifkan provider **Email/Password** di
Firebase Authentication, buat database Cloud Firestore di lokasi
`asia-southeast2`, lalu terapkan aturan dari `firestore.rules` melalui Firebase
Console atau `firebase deploy --only firestore:rules --project umkm-smart-be572`.

Akun Pemilik memakai Firebase Authentication. Saat login pertama akun Pemilik
lokal, password lamanya digunakan untuk membuat/menautkan akun Firebase, lalu
snapshot usaha disinkronkan ke dokumen milik UID tersebut. Data tetap tersimpan
lokal dan dapat dibuka saat Firebase offline. Hash password akun (termasuk Kasir)
tidak pernah dikirim ke Firestore; akun Kasir tetap tersimpan lokal di perangkat.

## Fitur

- Dashboard: omzet, laba, biaya, grafik 7 hari, target bulanan, dan peringatan stok.
- Katalog: pencarian, kategori, filter stok, pengurutan, tambah/edit/hapus,
  harga modal, margin, dan pengisian stok.
- Kasir: keranjang beberapa produk, validasi stok sebelum transaksi disimpan,
  pencatatan manual Tunai/QRIS, pembayaran BNI Virtual Account melalui Midtrans,
  riwayat status pembayaran online, dan bukti penjualan yang dapat disalin.
- Pengeluaran dengan kategori dan tanggal; riwayat dapat dicari dan difilter.
- Analisis per hari, 7 hari, atau bulan berjalan; produk terlaris, komposisi pembayaran,
  rincian laba, dan laporan yang dapat disalin sebagai ringkasan atau CSV.
- Studio promosi berbasis template offline dengan variasi draf dan salin ke clipboard.
- Profil usaha, pusat perhatian yang mengikuti stok aktual, dan panduan penggunaan.

## Penyimpanan lokal dan PHP/MySQL

Secara default, data disimpan sebagai snapshot JSON di perangkat melalui
`SharedPreferencesAsync`. Untuk menyimpan dan menyinkronkan seluruh data usaha
ke MySQL melalui PHP:

1. Salin folder `server` ke document root XAMPP, misalnya
   `C:\xampp\htdocs\umkm_api`.
2. Buat database dan tabel dengan menjalankan `server/schema.sql` di
   phpMyAdmin.
   Endpoint memerlukan PHP 8.1+ dengan ekstensi PDO MySQL dan cURL aktif.
3. Salin `server/config.example.php` menjadi `server/config.php`. Atur kredensial
   MySQL, ganti `api_token` dengan token acak yang panjang, dan isi
   `midtrans_server_key` dari dashboard Midtrans. Mulai dengan server key sandbox.
   Aktifkan metode BNI Virtual Account pada akun Midtrans Anda; server hanya
   menawarkan BNI VA dan mencatat hasil notifikasi pembayaran di tabel
   `payment_transactions`.
4. Di dashboard Midtrans, atur Payment Notification URL ke
   `https://alamat-server/umkm_api/payment.php?notification=1`. Webhook harus dapat
   diakses Midtrans melalui HTTPS pada server produksi.
5. Jalankan aplikasi, buka **Usaha → Penyimpanan database → PHP & MySQL**, lalu
   masukkan URL `api.php` dan token yang sama.
   - Android Emulator: `http://10.0.2.2/umkm_api/api.php`
   - Flutter Web di komputer XAMPP: `http://127.0.0.1/umkm_api/api.php`
   - Perangkat Android fisik: gunakan alamat IP komputer di jaringan lokal,
     misalnya `http://192.168.1.10/umkm_api/api.php`.

Ketika database masih kosong, snapshot lokal pertama dikirim ke server.
Jika database sudah berisi snapshot, data server dimuat ke perangkat dan
menggantikan data lokalnya. Perubahan berikutnya disimpan ke perangkat dan
server. Jika server tidak tersedia, aplikasi tetap memakai data lokal dan
menampilkan kegagalan sinkronisasi; gunakan **Coba lagi** setelah koneksi
pulih. Pembayaran online baru aktif setelah server, tabel pembayaran, callback
Midtrans, dan kredensial merchant disiapkan. Kunci server Midtrans hanya disimpan
di `server/config.php`, tidak pernah di aplikasi. Penjualan online dan stok baru
disimpan saat webhook settlement yang signature-nya valid diterima; riwayat online
memuat hingga 100 transaksi terbaru.

Pembayaran tunai dan QRIS usaha dicatat manual. Unggah gambar QRIS dari
**Usaha → Kode QRIS usaha**; gambar akan ditampilkan di checkout dan kasir
mengonfirmasi transaksi setelah pelanggan membayar. QRIS manual tidak diverifikasi
otomatis. Transfer BNI melalui Virtual Account memerlukan koneksi database PHP,
server key Midtrans, dan URL notifikasi Midtrans yang dapat diakses melalui HTTPS.
Midtrans menangani koneksi pembayaran ke BNI; aplikasi ini tidak terhubung langsung
ke API bank dan tidak memerlukan kredensial perbankan. Transfer manual tidak tersedia.

Reset histori dapat diatur di **Usaha → Reset dan arsip otomatis** (bulanan,
3/6/12 bulanan, atau nonaktif). Sebelum reset, semua histori penjualan dan
pengeluaran diekspor ke arsip Excel lokal yang dapat diunduh dari bagian yang
sama. Reset berjalan saat aplikasi dibuka atau kembali aktif setelah tanggal
jadwal; akun, profil, katalog produk, dan stok tetap dipertahankan.

API menggunakan satu snapshot untuk satu ruang usaha. Semua perangkat yang
menggunakan URL dan token sama berbagi data tersebut; ini belum mendukung
multi-akun atau penggabungan perubahan serentak. Token API adalah kunci bersama,
bukan autentikasi pengguna. Konfigurasi HTTP dan cleartext ditujukan untuk
pengembangan XAMPP di jaringan lokal saja. Jangan membuka API ke internet tanpa
HTTPS dan autentikasi per pengguna.

`server/config.php` tidak masuk Git. Jangan menaruh token produksi di repositori.

## Data dan batas penggunaan

Penulisan lokal diantrekan agar snapshot lama tidak menimpa perubahan baru.
Kegagalan menyimpan dan sinkronisasi ditampilkan di aplikasi; kegagalan membaca
data lokal menghentikan pembukaan ruang kerja agar data sebelumnya tidak tertimpa.

Penyimpanan ini ditujukan untuk prototipe/pencatatan ringan, belum menjadi
database transaksi produksi. Tunai/QRIS/Transfer manual tetap merupakan pencatatan,
bukan verifikasi pembayaran. CSV adalah salinan laporan, bukan cadangan yang dapat
dipulihkan otomatis. Pemakaian produksi memerlukan backup/restore dan strategi
sinkronisasi sesuai kebutuhan.

Laba = **omzet − modal produk terjual − pengeluaran**. Pengisian stok hanya menambah
persediaan. Hindari mencatat biaya modal yang sama sebagai pengeluaran lagi.

## Struktur

- `lib/main.dart`: tema, aplikasi, dan navigasi adaptif.
- `lib/data/store.dart`: model, perhitungan periode, transaksi, dan penyimpanan.
- `lib/data/php_database.dart`: klien HTTP untuk API PHP.
- `lib/data/midtrans_payments.dart`: klien pembayaran online dan riwayat Midtrans.
- `server/`: endpoint PHP, webhook Midtrans, dan skema MySQL.
- `lib/ui/`: komponen visual dan halaman aplikasi.
- `test/`: pengujian persediaan, keuangan, penyimpanan, dan alur antarmuka.

## Verifikasi

```sh
flutter analyze
flutter test
flutter build apk --debug
```
