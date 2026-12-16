# Xema Backend

Laravel dan MySQL untuk Flutter Xema. Folder ini berisi struktur database kosong untuk instalasi baru.

## Jalankan di laptop tim

1. Gunakan PHP 8.4, Composer, dan MySQL atau MariaDB. Jalankan `composer install` dari folder ini.
2. Salin `.env.example` ke `.env`, sesuaikan pengaturan MySQL, lalu jalankan `php artisan key:generate`.
3. Untuk database baru, buat database kosong bernama `db_xema`, lalu impor `database/schema.sql` melalui phpMyAdmin. Untuk instalasi Xema yang sudah berjalan, gunakan database yang sudah ada. Skema ini mencakup tabel Xema yang dipakai aplikasi.
4. Jalankan `php artisan serve --host=127.0.0.1 --port=8000`. Cek `http://127.0.0.1:8000/api/health`. Emulator Android memakai `http://10.0.2.2:8000/api`.

## Firebase dan Midtrans Sandbox

- Isi `FIREBASE_AUTH_API_KEY` di `.env` dengan API key project Firebase yang sama dengan konfigurasi Flutter. Gunakan `google-services.json` project tim di `../android/app/`.
- Untuk FCM, letakkan file service account tim di `storage/app/firebase-service-account.json`.
- Untuk pembayaran uji, isi `MIDTRANS_SERVER_KEY` dengan server key Sandbox.
- Dashboard tersedia di `/admin/login`. Database kosong perlu akun lokal dengan peran `admin` dan kata sandi yang di-hash oleh Laravel.

API untuk inquiry, checkout, dan status PLN serta lookup penerima E-Wallet masih perlu digabung dari backend rekan tim.
