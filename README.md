# Booking Lapangan (Kelompok 4)

Aplikasi booking lapangan olahraga (Flutter + SQLite).

## Menjalankan di Chrome
1. Buka terminal di folder ini (yang ada pubspec.yaml)
2. `flutter pub get`
3. `flutter run -d chrome --web-port 8080`

File `web/sqlite3.wasm` dan `web/sqflite_sw.js` sudah disertakan, jadi tidak perlu setup SQLite web lagi.
Jika halaman putih: hentikan (Ctrl+C), lalu `flutter clean` dan ulangi langkah 2-3.

## Menjalankan di Android
`flutter run` (sambungkan HP/emulator). Flutter akan membuat `android/local.properties` otomatis.

## Akun admin bawaan
- Email: admin@lapangan.com
- Password: admin123
Penyewa mendaftar sendiri lewat layar Daftar.

## Aturan bisnis (v2)
- Jam lapangan otomatis: buka 08:00, tutup 01:00 (dini hari), slot per 1 jam. Tidak ada input slot manual.
- Booking 1 sampai 4 jam berurutan. Pengaturan ada di `lib/utils/constants.dart` (class `Operasional`).
- Booking berstatus `menunggu` dan `dikonfirmasi` memblokir jam. `menunggu` ditahan 60 menit lalu otomatis `kedaluwarsa`.
- Alur penyewa: pilih jam -> bayar lewat QR (QRIS dinamis, nominal terisi) -> tekan "Saya sudah bayar" -> admin verifikasi.
- Admin hanya menekan Setujui atau Tolak (alasan wajib). Setujui aktif setelah penyewa menandai sudah bayar.
- Status `selesai` otomatis setelah jam selesai lewat. Penyewa bisa membatalkan (booking terkonfirmasi: minimal 2 jam sebelum main).

## Mengaktifkan QR pembayaran
1. Login admin -> tab Ringkasan -> ikon QR di kanan atas.
2. Tempel teks QRIS statis toko (scan QRIS toko dengan pembaca QR biasa, salin teks yang diawali 000201).
3. Simpan. Setiap booking otomatis menampilkan QRIS dinamis dengan nominal sesuai total.

Database naik ke versi 2; data booking lama dimigrasikan otomatis. Jalankan `flutter pub get` (ada paket baru `qr_flutter`), lalu `flutter test`.
