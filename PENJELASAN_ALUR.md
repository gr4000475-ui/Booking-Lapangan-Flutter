# Penjelasan Alur Aplikasi Booking Lapangan

Ringkasan singkat untuk memahami arsitektur proyek sebelum menjawab pertanyaan.

## Arsitektur
- **Flutter** (klien): tampilan dan logika di sisi aplikasi (`lib/`).
- **Supabase** (server): database PostgreSQL online, login (Supabase Auth), dan fungsi SQL (`supabase/schema.sql`).
- Aturan bisnis yang butuh konsistensi (cek bentrok jadwal, batas 3 booking aktif, kedaluwarsa, setujui/tolak/batal) dijalankan di **server** lewat fungsi SQL, bukan di aplikasi.

## Alur Utama
1. **Buka aplikasi**: `main.dart` menyambung ke Supabase, lalu membuka `SplashScreen`.
2. **Splash**: cek sesi login. Belum login -> `LoginScreen`. Sudah login -> `MainShell`.
3. **Penyewa booking**: pilih lapangan -> `BookingFormScreen` -> `db_helper.buatBooking()` -> fungsi SQL `buat_booking`.
4. **Pembayaran**: `PembayaranScreen` menampilkan QRIS dinamis (`utils/qris.dart`). Penyewa menekan "Saya sudah bayar".
5. **Admin verifikasi**: `RiwayatScreen` -> Setujui atau Tolak -> fungsi SQL `konfirmasi` atau `tolak`.
6. **Status booking** berubah sesuai aturan di `utils/constants.dart` (`StatusBooking`).

## Patungan
Satu booking dibayar beberapa orang lewat kode patungan. Tiap anggota punya tagihan DP (50%) lalu pelunasan. Admin memverifikasi tiap pembayaran, dan milestone 50% serta 100% dihitung di server (`verifikasi_bayar`).

## Sparing
Tim A membuat postingan "cari lawan". Tim B menantang, lalu Tim A menerima atau menolak. Data kontak WhatsApp tim B hanya bisa dilihat pihak yang berhak (diatur RLS).

## Keamanan
- **Row Level Security (RLS)**: setiap tabel punya aturan siapa yang boleh membaca. Penyewa hanya melihat datanya sendiri, admin melihat semua.
- **Anon key** boleh ada di aplikasi karena dijaga RLS. **Service role key tidak boleh** dipakai di aplikasi.
- Role baru selalu `user`. Admin hanya diangkat lewat SQL.

## Peta Folder `lib/`
| Folder | Isi |
|---|---|
| `config/` | Alamat dan kunci Supabase |
| `database/` | `db_helper.dart`: semua pemanggilan ke server |
| `models/` | Bentuk data (Booking, Lapangan, Sparing, Patungan, User) |
| `services/` | Login/logout dan sesi |
| `utils/` | Konstanta, validasi, format, QRIS, WhatsApp, Instagram, statistik |
| `theme/` | Warna dan gaya teks |
| `widgets/` | Komponen tampilan yang dipakai ulang |
| `screens/` | Halaman aplikasi, dibagi per fitur |
