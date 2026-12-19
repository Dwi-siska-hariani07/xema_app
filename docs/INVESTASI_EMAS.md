# Investasi Emas Xema

Fitur Flutter Beli/Jual Emas menggunakan API Laravel, sesi Sanctum dari Firebase Auth, dan satu database MySQL/MariaDB Xema. Saldo emas, saldo Rupiah, dan riwayat diambil dari backend. Harga di API saat ini merupakan harga tetap untuk proyek akademik, bukan harga pasar real-time.

## Menjalankan bersama tim

- Gunakan backend dalam folder `xema_backend` repositori ini (atau sinkronkan kode fitur emas ke instalasi backend tim yang sudah berjalan).
- Pertahankan proyek Firebase dan database bersama yang sudah digunakan tim.
- Konfigurasi lokal: `android/app/google-services.json`, `xema_backend/.env` (termasuk `FIREBASE_AUTH_API_KEY` dan koneksi MySQL), dan `xema_backend/storage/app/firebase-service-account.json` untuk push FCM. Dapatkan file tersebut melalui pemilik proyek secara privat. Jangan commit kredensial, dump data pengguna, atau token.
- Database uji baru: buat database kosong, arahkan konfigurasi lokal ke database uji, lalu jalankan `php artisan migrate` dari folder backend. Jangan mengimpor schema SQL dan menjalankan semua migration sekaligus.
- Database tim yang sudah ada: cadangkan terlebih dahulu dan cek `php artisan migrate:status` serta struktur tabel. Migration emas adalah `2026_12_16_000004_create_gold_trades_table.php` dan `2026_12_17_000001_add_settlement_details_to_gold_trades_table.php`. Jalankan sesuai kondisi database dan persetujuan tim; jangan gunakan `migrate:fresh`, `reset`, atau `rollback` pada database aktif.
- Jalankan backend pada port 8000; emulator Android memakai URL `http://10.0.2.2:8000/api` secara default.

## Alur dan API

1. Login Firebase dan pertukarkan ID token dengan sesi Laravel melalui `/api/auth/firebase-sync`.
2. Ambil saldo, harga, serta limit dari `GET /api/gold/summary`.
3. Beli via `POST /api/gold/buy`; jual dalam Rupiah via `POST /api/gold/sell/quote` lalu `POST /api/gold/sell`, konfirmasi harga dan PIN transaksi.
4. Minimum jual Rupiah Rp100.000; gram yang dikurangi dihitung dengan presisi empat desimal dan maksimum jual 100 gram per hari. Server melakukan validasi ulang sebelum pemrosesan.
5. Transaksi memakai request ID untuk mencegah pemrosesan ulang, memperbarui saldo secara atomik, menyimpan referensi dan riwayat, lalu mencatat Inbox dan mengupayakan FCM jika tersedia. Riwayat juga terlihat pada dashboard dan daftar transaksi admin.

## Pengujian

- Flutter: `flutter test test/gold_screen_test.dart`.
- Laravel: `php artisan test --filter "GoldApiTest|FirebaseMobileAuthTest"`. Pastikan lingkungan testing menggunakan SQLite :memory: atau database uji terpisah, bukan database aktif. Firebase di tes backend disimulasikan dengan HTTP fake.
- `test/mobile_laravel_test.dart` memerlukan fixture Laravel dan penyedia Firebase palsu yang terpisah; dilewati secara default. Push FCM asli memerlukan konfigurasi perangkat dan proyek Firebase tim.
