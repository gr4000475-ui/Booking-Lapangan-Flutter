# Panduan Database Online (Supabase)

Data sekarang tersimpan di server Supabase (PostgreSQL), bukan di perangkat.
Akun, lapangan, dan booking yang sama bisa dibuka dari HP, laptop, atau browser mana pun.

## Langkah 1 - Buat project Supabase (gratis)
1. Buka https://supabase.com, daftar, lalu **New project**.
2. Isi nama project, buat database password (simpan), pilih region **Southeast Asia (Singapore)**.
3. Tunggu sampai project siap (1-2 menit).

## Langkah 2 - Matikan konfirmasi email (untuk demo)
Authentication > Sign In / Providers > Email > matikan **Confirm email** > Save.
Jika dibiarkan aktif, akun baru harus klik link di email dulu sebelum bisa login.

## Langkah 3 - Buat tabel dan aturan keamanan
> Sudah pernah menjalankan versi sebelumnya? Jalankan ulang seluruh `schema.sql` lagi. Aman, data lama tidak terhapus.

1. SQL Editor > New query.
2. Buka file `supabase/schema.sql`, salin seluruh isinya, tempel, lalu **Run**.
3. Harus muncul "Success. No rows returned". Boleh dijalankan ulang jika perlu.

## Langkah 4 - Buat akun admin
1. Authentication > Users > **Add user** > Create new user.
2. Email `admin@lapangan.com`, password `admin123`, centang **Auto Confirm User**.
3. Kembali ke SQL Editor, jalankan:
   ```sql
   update public.users set role = 'admin' where email = 'admin@lapangan.com';
   ```
   Ganti email/password sesuai kebutuhan. Password admin sebaiknya diganti kalau aplikasi dipamerkan ke publik.

## Langkah 5 - Hubungkan aplikasi
1. Project Settings > API. Salin **Project URL** dan key **anon public**.
2. Isi di `lib/config/supabase_config.dart`.
3. Jangan pakai key `service_role` di aplikasi.

## Langkah 6 - Jalankan
```
flutter pub get
flutter run -d chrome        # atau pilih perangkat Android
```
File `pubspec.lock` sengaja dihapus agar paket baru (supabase_flutter) di-resolve ulang.

## Cara menguji lintas perangkat
1. Login sebagai admin di Chrome, tambah satu lapangan.
2. Buka aplikasi di perangkat lain (atau jendela Incognito), daftar akun penyewa. Lapangan tadi sudah muncul.
3. Penyewa booking dan tandai sudah bayar. Di Chrome admin, buka Riwayat lalu tekan setujui.
4. Data bisa dilihat juga di Supabase > Table Editor.

## Yang berubah dibanding versi SQLite
| Hal | Sebelumnya | Sekarang |
|---|---|---|
| Penyimpanan | SQLite di perangkat | PostgreSQL di Supabase |
| Login | tabel users + SHA-256 | Supabase Auth (password di-hash server) |
| Tabel users | id, nama, email, password, role | id, auth_id, nama, email, role |
| Cek bentrok, batas 3 booking, kedaluwarsa, setujui/tolak/batal | di aplikasi | fungsi SQL di server (satu transaksi) |
| Keamanan | tidak ada | Row Level Security: penyewa hanya melihat booking miliknya, hanya admin yang mengelola lapangan, menyetujui, dan mengatur QRIS |

## Catatan
- Zona waktu server memakai **Asia/Jakarta (WIB)**. Jika perangkat berada di zona lain, hitung mundur pembayaran bisa bergeser.
- Paket gratis Supabase menjeda project yang tidak aktif 7 hari. Buka dashboard lalu **Restore** jika itu terjadi.
- Kode ini belum dijalankan terhadap Supabase sungguhan. Jika ada pesan error saat Langkah 3 atau saat aplikasi dibuka, kirim pesan error itu agar bisa diperbaiki.

## Fitur Sparing (cari lawan antar 2 tim)
Tab baru **Sparing** di navigasi bawah.

**Alur**
1. Tim A tekan **Cari lawan**, isi nama tim, **nomor WhatsApp**, jenis olahraga, lapangan (boleh belum ditentukan), tanggal, jam, level, dan catatan.
2. Postingan tampil di tab **Terbuka**. Nomor WhatsApp Tim A ikut tampil di postingan, dengan tombol **Chat WhatsApp** dan salin nomor.
3. Tim B tekan **Tantang tim ini**, isi nama tim dan nomor WhatsApp-nya. Status berubah menjadi *Ada tantangan*.
4. Tim A melihat nama dan WhatsApp Tim B, lalu **Terima** atau **Tolak**. Jika ditolak, postingan terbuka lagi untuk tim lain. Jika diterima, status menjadi *Cocok* dan tombol **Lanjut booking lapangan** muncul jika lapangan sudah dipilih.
5. Tim B bisa menarik tantangannya sebelum dijawab. Tim A bisa membatalkan postingannya. Admin bisa menghapus postingan (moderasi).

**Aturan**
- Maksimal 3 postingan aktif per pengguna, jadwal maksimal 30 hari ke depan.
- Postingan yang waktunya lewat dan belum cocok otomatis menjadi *Kedaluwarsa*.
- Nomor diterima dalam bentuk 08xx, 8xx, atau +62, lalu disimpan sebagai 62xxxxxxxxxx.
- Satu postingan hanya menerima satu tantangan pada satu waktu.

**Privasi nomor WhatsApp**
- WhatsApp **Tim A** tampil untuk semua pengguna yang login (sesuai tujuan postingan).
- WhatsApp **Tim B** hanya terlihat oleh Tim A, Tim B sendiri, dan admin (diatur Row Level Security).

**Tabel baru:** `sparing` dan `sparing_lawan`. **Paket baru:** `url_launcher` (membuka WhatsApp), jalankan `flutter pub get`.

## Fitur Patungan + Milestone pembayaran
Untuk booking biasa yang dibayar beberapa orang. Terpisah dari fitur Sparing.

**Membuat patungan**
1. Di form booking, pilih tanggal, jam, dan durasi, lalu aktifkan **Patungan dengan teman** dan pilih jumlah orang (2 sampai 10).
2. Total dibagi rata. Sisa pembulatan ditanggung pembuat. Contoh: Rp100.000 untuk 3 orang menjadi Rp33.334 (pembuat) + Rp33.333 + Rp33.333.
3. Aplikasi membuka halaman **Patungan** berisi kode 6 karakter dan tombol **Bagikan lewat WhatsApp**.
4. Teman membuka tab **Riwayat**, tekan **Gabung patungan**, masukkan kode, lihat ringkasan, lalu konfirmasi.

**Milestone per orang (cicilan pribadi)**
Setiap anggota punya dua tagihan: **DP 50%** lalu **Pelunasan**. Pelunasan baru bisa dibayar setelah DP ditandai dibayar. Pembayaran memakai QRIS dinamis dengan nominal tahap itu, lalu anggota menekan **Saya sudah bayar**.

**Milestone bersama (progress booking)**
Admin memverifikasi tiap pembayaran dari halaman Patungan (tombol **Verifikasi** atau **Tolak**). Hanya pembayaran yang sudah diverifikasi yang dihitung sebagai "terkumpul".

| Milestone | Yang terjadi |
|---|---|
| Awal | Jam ditahan. Tenggat DP: 24 jam, atau paling lambat 3 jam sebelum main |
| 50% terkumpul | Jam diamankan, tenggat diperpanjang sampai **2 jam sebelum main** (batas pelunasan) |
| 100% terkumpul | Booking **otomatis dikonfirmasi** dan lunas, tidak perlu tombol Setujui |
| Tenggat lewat tanpa tercapai | Booking kedaluwarsa dan jam dilepas |

**Aturan**
- Patungan butuh jadwal minimal **6 jam** dari sekarang, supaya ada waktu untuk DP dan pelunasan.
- Anggota boleh keluar selama belum menandai pembayaran apa pun. Pembuat tidak bisa keluar, tetapi bisa membatalkan booking.
- Jika sudah ada pembayaran yang terverifikasi, pembatalan lewat aplikasi ditolak. Pengembalian dana dilakukan **manual** oleh admin (aplikasi belum mengurus refund). Halaman Patungan menampilkan peringatan jumlah yang perlu dikembalikan.
- Di booking patungan, tombol Setujui admin dinonaktifkan. Persetujuan terjadi lewat verifikasi pembayaran.
- Nama anggota disimpan sebagai salinan saat bergabung, karena tabel `users` tertutup untuk pengguna lain.

**Tabel baru:** `patungan_anggota`, `patungan_bayar`. **Kolom baru di `booking`:** `patungan`, `jumlah_orang`, `kode_patungan`, `terkumpul`, `dp_tercapai`, `batas_dp`, `batas_lunas`.

**Penting saat menjalankan ulang schema.sql:** fungsi `buat_booking` berganti parameter (menambah `p_jumlah_orang`). Skrip sudah menghapus versi lamanya otomatis, jadi cukup jalankan seluruh isinya sekali lagi.

## Cara menguji patungan
1. Daftar 2 akun penyewa (A dan B) dan siapkan admin.
2. Login A, pilih lapangan, jam minimal 6 jam ke depan, aktifkan patungan 2 orang, tekan **Buat patungan**. Catat kodenya.
3. Login B (jendela Incognito), Riwayat > **Gabung patungan**, masukkan kode.
4. A dan B masing-masing bayar DP lalu tekan **Saya sudah bayar**.
5. Login admin, buka booking itu dari Riwayat > **Kelola pembayaran**, verifikasi DP A dan DP B. Milestone 50% tercentang.
6. A dan B membayar pelunasan, admin memverifikasi. Milestone 100% tercentang dan booking menjadi **dikonfirmasi** otomatis.
