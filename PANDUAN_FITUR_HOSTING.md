# Panduan Lupa Password, QRIS Demo, Database & Hosting

Panduan ini melengkapi `PANDUAN_SUPABASE.md`. Urutan pengerjaan: **A → B → C → D**.

---

## A. Database: tetap pakai Supabase? **Ya, sudah pilihan terbaik.**

| Opsi | Cocok? | Alasan |
|---|---|---|
| **Supabase** (dipakai sekarang) | ⭐ Terbaik | PostgreSQL relasional (pas untuk booking, cek bentrok, transaksi), Auth + reset password bawaan, Row Level Security, gratis 500 MB, sudah terintegrasi di kode |
| Firebase (Firestore) | Bagus, tapi… | NoSQL, cek bentrok jadwal lebih ribet, harus tulis ulang semua `db_helper.dart` & `schema.sql` |
| Appwrite Cloud | Lumayan | Mirip Supabase, tapi komunitas Flutter & dokumentasi SQL lebih sedikit |
| PocketBase / MySQL + Laravel | Kurang | Harus sewa/kelola server sendiri agar bisa diakses publik |

Kesimpulan: **jangan pindah**. Aplikasi sudah memakai fitur unggulan Supabase (fungsi SQL dalam satu transaksi + RLS), dan ini nilai plus saat presentasi.

> Paket gratis Supabase **menjeda project setelah 7 hari tidak dipakai**. Buka dashboard 1 hari sebelum demo/presentasi, klik **Restore** bila perlu.

---

## B. Mengaktifkan fitur Lupa Password (wajib, 5 menit)

Alur di aplikasi: **Login → "Lupa password?" → isi email → masukkan kode OTP dari email → buat password baru**.
Memakai kode OTP (bukan link) supaya jalan di **Android, iOS, dan web** tanpa pengaturan deep link.

### 1. Ubah template email
Supabase → **Authentication → Emails → Templates → Reset Password**, ganti isi *Message body* menjadi:

```html
<h2>Reset Password - Booking Lapangan</h2>
<p>Kode reset password kamu:</p>
<h1 style="letter-spacing:6px">{{ .Token }}</h1>
<p>Masukkan kode ini di aplikasi. Kode berlaku sementara.</p>
<p>Versi web? Bisa juga klik: <a href="{{ .ConfirmationURL }}">Reset password</a></p>
<p>Abaikan email ini jika kamu tidak meminta reset password.</p>
```
Subject: `Kode Reset Password`. Klik **Save**.

> `{{ .Token }}` adalah bagian terpenting. Tanpa ini, email hanya berisi link dan kode tidak muncul.

### 2. Atur URL (untuk link di versi web)
Supabase → **Authentication → URL Configuration**:
- **Site URL**: alamat hosting web kamu (lihat bagian C), misal `https://booking-lapangan-k4.netlify.app`
- **Redirect URLs**: tambahkan
  - `http://localhost:*/**` (saat `flutter run -d chrome`)
  - `https://booking-lapangan-k4.netlify.app/**`

### 3. Batas email (penting saat demo)
Server email bawaan Supabase hanya mengirim **beberapa email per jam** (untuk uji coba). Jika muncul pesan *"Terlalu sering meminta kode"*:
- tunggu ±1 jam, **atau**
- pasang SMTP gratis: daftar di **Brevo** (300 email/hari gratis) atau **Resend**, lalu isi di Supabase → **Project Settings → Authentication → SMTP Settings**. Setelah itu batasnya bisa dinaikkan di **Authentication → Rate Limits**.

### Cara menguji
1. Daftar akun pakai **email asli** milikmu (Gmail dsb.).
2. Logout → **Lupa password?** → isi email → **Kirim kode reset**.
3. Buka email (cek Spam), masukkan kode → isi password baru → **Simpan**.
4. Login dengan password baru. Password lama sudah tidak berlaku.

---

## C. QRIS Pembayaran

Tidak perlu pengaturan apa pun. Selama admin **belum** menempelkan QRIS toko di menu *Pengaturan Pembayaran*, aplikasi otomatis menampilkan **QRIS bawaan** `GOR KELOMPOK 4` (NMID `ID1024000000004`) lengkap dengan nominal total bayar.

- QR yang tampil formatnya sah standar EMVCo/QRIS (nominal tersisip di tag `54`, CRC benar), namun merchant fiktif sehingga tidak memindahkan uang sungguhan.
- Setelah melihat QRIS dan nominalnya, penyewa cukup menekan **"Saya sudah bayar"**, lalu booking berstatus **Menunggu verifikasi admin** hingga admin menyetujuinya. Berlaku juga untuk DP/pelunasan **Patungan**.

---

## D. Hosting agar bisa diakses publik

Database sudah online (Supabase), jadi yang perlu di-hosting hanya **tampilan aplikasinya**.

### D1. Versi Web (paling mudah dibagikan ke dosen: cukup kirim link)

```powershell
flutter build web --release
```
Hasil ada di folder `build/web`.

**Opsi 1 – Netlify Drop (tercepat, tanpa install apa pun)**
1. Buka https://app.netlify.com/drop dan login (bisa pakai GitHub/Google).
2. Seret folder `build\web` ke halaman itu. Selesai, langsung dapat link `https://xxxx.netlify.app`.
3. *Site configuration → Change site name* agar link rapi, misal `booking-lapangan-k4`.
4. Setiap update: build ulang, lalu di tab **Deploys** seret lagi folder `build\web`.

**Opsi 2 – Firebase Hosting** (gratis, cepat di Indonesia)
```powershell
npm install -g firebase-tools
firebase login
firebase init hosting     # public directory: build/web, single-page app: Yes
firebase deploy
```

**Opsi 3 – GitHub Pages** (jika kode sudah di GitHub)
```powershell
flutter build web --release --base-href "/NAMA-REPO/"
```
lalu unggah isi `build/web` ke branch `gh-pages`.

Setelah dapat link, **jangan lupa** isi link tersebut di Supabase (langkah B2).

> Fitur lokasi (geolocator) di web butuh HTTPS. Semua opsi di atas sudah HTTPS otomatis.

### D2. Versi Android (APK)

```powershell
flutter build apk --release --split-per-abi
```
File: `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` (untuk hampir semua HP Android modern).
Bagikan lewat **GitHub Releases** atau **Google Drive**. Saat dipasang, HP akan meminta izin "instal dari sumber tak dikenal".

Opsional: ganti nama aplikasi di `android/app/src/main/AndroidManifest.xml` (`android:label="grflutter"` → `"Booking Lapangan"`).

---

## E. Usulan tambahan (agar nilai lebih tinggi)

| Usulan | Manfaat | Tingkat kesulitan |
|---|---|---|
| **Realtime Supabase** di halaman Riwayat admin | Booking baru muncul tanpa refresh, terlihat "wow" saat demo | Mudah |
| **Upload foto lapangan** (Supabase Storage) | Lapangan tampil dengan foto asli | Sedang |
| **Ulasan & rating** lapangan setelah booking selesai | Fitur sosial, data untuk dashboard | Sedang |
| **Grafik pendapatan** per minggu di dashboard admin | Visualisasi data (paket `fl_chart`) | Sedang |
| **Ganti password** dari halaman Profil | Melengkapi fitur akun | Mudah (pakai `AuthService.simpanPasswordBaru`) |
| **Struk/e-ticket PDF** booking dikonfirmasi | Bukti booking bisa diunduh | Sedang |
| **Notifikasi** (Firebase Cloud Messaging) saat booking disetujui | Pengalaman seperti aplikasi nyata | Sulit |

Untuk presentasi, siapkan **akun demo** (1 admin + 2 penyewa) dan tuliskan di README agar dosen bisa mencoba langsung dari link web.
