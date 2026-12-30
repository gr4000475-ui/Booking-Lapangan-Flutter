-- Skema database Supabase: tabel, fungsi SQL (aturan bisnis di server), dan keamanan RLS. Lihat bagian-bagian bernomor di dalam file.

-- =====================================================================
-- DATABASE ONLINE - BOOKING LAPANGAN (Supabase / PostgreSQL)
-- Cara pakai: Supabase Dashboard > SQL Editor > New query > tempel semua > Run
-- Aman dijalankan ulang (memakai IF NOT EXISTS / CREATE OR REPLACE).
-- =====================================================================

create extension if not exists btree_gist;

-- ---------------------------------------------------------------------
-- 1. TABEL
-- ---------------------------------------------------------------------
-- Login/password ditangani Supabase Auth (auth.users). Tabel users ini hanya
-- menyimpan profil + role dan terhubung lewat auth_id.
create table if not exists public.users (
  id       bigint generated always as identity primary key,
  auth_id  uuid   not null unique references auth.users(id) on delete cascade,
  nama     text   not null,
  email    text   not null unique,
  role     text   not null default 'user' check (role in ('admin', 'user'))
);

create table if not exists public.jenis_olahraga (
  id    bigint generated always as identity primary key,
  nama  text   not null unique
);

create table if not exists public.lapangan (
  id             bigint generated always as identity primary key,
  id_jenis       bigint not null references public.jenis_olahraga(id),
  nama           text   not null,
  alamat         text   not null,
  harga_per_jam  integer not null check (harga_per_jam >= 0),
  latitude       double precision not null,
  longitude      double precision not null,
  deskripsi      text   not null default ''
);

-- Link Instagram untuk melihat foto lapangan (opsional).
alter table public.lapangan add column if not exists instagram text not null default '';

-- Kolom waktu sengaja bertipe text 'YYYY-MM-DD HH24:MI:SS' (waktu WIB),
-- sama dengan format yang dipakai aplikasi sebelumnya.
create table if not exists public.booking (
  id               bigint generated always as identity primary key,
  id_user          bigint  not null references public.users(id),
  id_lapangan      bigint  not null references public.lapangan(id),
  tanggal          text    not null,
  mulai_menit      integer not null,
  selesai_menit    integer not null,
  durasi_jam       integer not null,
  tanggal_booking  text    not null,
  status           text    not null check (status in
                     ('menunggu','dikonfirmasi','ditolak','dibatalkan','kedaluwarsa','selesai')),
  status_bayar     text    not null default 'belum_bayar' check (status_bayar in
                     ('belum_bayar','menunggu_verifikasi','lunas')),
  total_harga      integer not null,
  catatan          text    not null default '',
  alasan           text    not null default '',
  batas_konfirmasi text    not null,
  mulai_at         text    not null,
  selesai_at       text    not null,
  -- Jaring pengaman terakhir: database menolak dua booking aktif yang bentrok.
  constraint booking_tidak_bentrok exclude using gist (
    id_lapangan with =,
    tanggal with =,
    int4range(mulai_menit, selesai_menit) with &&
  ) where (status in ('menunggu', 'dikonfirmasi'))
);

create index if not exists idx_booking_user on public.booking(id_user);
create index if not exists idx_booking_lapangan_tanggal on public.booking(id_lapangan, tanggal);

-- ---- Patungan: satu booking dibayar beberapa orang ----
-- terkumpul    : total pembayaran yang sudah DIVERIFIKASI admin (untuk milestone bersama)
-- dp_tercapai  : milestone 50% sudah tercapai
-- batas_dp     : tenggat DP (maks 24 jam, paling lambat 3 jam sebelum main)
-- batas_lunas  : tenggat pelunasan (2 jam sebelum main), dipakai setelah milestone 50%
alter table public.booking
  add column if not exists patungan       boolean not null default false,
  add column if not exists jumlah_orang   integer not null default 1 check (jumlah_orang between 1 and 10),
  add column if not exists kode_patungan  text unique,
  add column if not exists terkumpul      integer not null default 0,
  add column if not exists dp_tercapai    boolean not null default false,
  add column if not exists batas_dp       text,
  add column if not exists batas_lunas    text;

create table if not exists public.patungan_anggota (
  id            bigint generated always as identity primary key,
  id_booking    bigint  not null references public.booking(id) on delete cascade,
  id_user       bigint  not null references public.users(id),
  nama          text    not null,      -- salinan nama saat bergabung (tabel users tertutup untuk orang lain)
  tagihan       integer not null check (tagihan >= 0),
  bergabung_at  text    not null,
  unique (id_booking, id_user)
);

-- Milestone per orang: setiap anggota punya 2 tagihan, DP (50%) lalu pelunasan.
-- DP dibulatkan ke ATAS agar total semua DP selalu >= 50% total booking
-- (jika dibulatkan ke bawah, milestone 50% bersama bisa meleset beberapa rupiah).
create table if not exists public.patungan_bayar (
  id               bigint generated always as identity primary key,
  id_anggota       bigint  not null references public.patungan_anggota(id) on delete cascade,
  id_booking       bigint  not null references public.booking(id) on delete cascade,
  tahap            text    not null check (tahap in ('dp', 'pelunasan')),
  jumlah           integer not null check (jumlah >= 0),
  status           text    not null default 'belum_bayar'
                     check (status in ('belum_bayar', 'menunggu_verifikasi', 'lunas')),
  ditandai_at      text,
  diverifikasi_at  text,
  unique (id_anggota, tahap)
);
create index if not exists idx_patungan_bayar_booking on public.patungan_bayar(id_booking);

create table if not exists public.pengaturan (
  kunci  text primary key,
  nilai  text not null
);

-- ---- Fitur sparing (cari lawan antar 2 tim) ----
-- Satu postingan = Tim A mencari lawan. Tim B menantang, Tim A menerima/menolak.
create table if not exists public.sparing (
  id           bigint generated always as identity primary key,
  id_user_a    bigint  not null references public.users(id),
  nama_tim_a   text    not null,
  wa_a         text    not null,                 -- nomor WhatsApp tim A, format 62xxxxxxxxxx
  id_jenis     bigint  not null references public.jenis_olahraga(id),
  id_lapangan  bigint  references public.lapangan(id) on delete set null, -- boleh belum ditentukan
  tanggal      text    not null,
  mulai_menit  integer not null,
  mulai_at     text    not null,
  level        text    not null check (level in ('Santai', 'Menengah', 'Kompetitif')),
  catatan      text    not null default '',
  status       text    not null default 'terbuka' check (status in
                 ('terbuka', 'menunggu', 'cocok', 'batal', 'kedaluwarsa')),
  dibuat_at    text    not null
);

-- Tim penantang disimpan terpisah agar nomor WA-nya hanya terlihat oleh
-- tim A, tim B sendiri, dan admin (RLS bekerja per baris, bukan per kolom).
create table if not exists public.sparing_lawan (
  id_sparing  bigint primary key references public.sparing(id) on delete cascade,
  id_user     bigint not null references public.users(id),
  nama_tim    text   not null,
  wa          text   not null
);

create index if not exists idx_sparing_status on public.sparing(status, tanggal);

-- ---------------------------------------------------------------------
-- 2. FUNGSI BANTU
-- ---------------------------------------------------------------------
create or replace function public.now_wib() returns timestamp
language sql stable as $$
  select (now() at time zone 'Asia/Jakarta')
$$;

create or replace function public.fmt_waktu(t timestamp) returns text
language sql immutable as $$
  select to_char(t, 'YYYY-MM-DD HH24:MI:SS')
$$;

-- id baris public.users milik pengguna yang sedang login
create or replace function public.id_pengguna() returns bigint
language sql stable security definer set search_path = public as $$
  select id from public.users where auth_id = auth.uid()
$$;

create or replace function public.adalah_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select role = 'admin' from public.users where auth_id = auth.uid()), false)
$$;

-- Setiap akun baru di Supabase Auth otomatis dibuatkan profil dengan role 'user'.
-- Role TIDAK bisa ditentukan dari aplikasi; admin hanya diangkat lewat SQL (langkah 6).
create or replace function public.buat_profil() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.users (auth_id, nama, email, role)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'nama'), ''), split_part(new.email, '@', 1)),
    lower(new.email),
    'user'
  )
  on conflict (auth_id) do nothing;
  return new;
end $$;

drop trigger if exists setelah_user_dibuat on auth.users;
create trigger setelah_user_dibuat
  after insert on auth.users
  for each row execute function public.buat_profil();

-- ---------------------------------------------------------------------
-- 3. ATURAN OTOMATIS & PROSES BOOKING (dijalankan di server)
-- ---------------------------------------------------------------------
-- Booking "menunggu" yang lewat batas waktu -> kedaluwarsa;
-- booking "dikonfirmasi" yang jamnya sudah lewat -> selesai.
create or replace function public.perbarui_otomatis() returns void
language plpgsql security definer set search_path = public as $$
declare
  s text := public.fmt_waktu(public.now_wib());
begin
  update public.booking set status = 'kedaluwarsa'
   where status = 'menunggu' and (batas_konfirmasi < s or mulai_at < s);
  update public.booking set status = 'selesai'
   where status = 'dikonfirmasi' and selesai_at < s;
  -- Sparing yang waktunya lewat dan belum cocok -> kedaluwarsa.
  update public.sparing set status = 'kedaluwarsa'
   where status in ('terbuka', 'menunggu') and mulai_at < s;
end $$;

-- Jam yang sudah terpakai (semua pengguna) tanpa membuka data pribadi booking.
create or replace function public.jam_terpakai(p_id_lapangan bigint, p_tanggal text)
returns table (m_mulai integer, m_selesai integer)
language plpgsql security definer set search_path = public as $$
begin
  perform public.perbarui_otomatis();
  return query
    select b.mulai_menit, b.selesai_menit
      from public.booking b
     where b.id_lapangan = p_id_lapangan
       and b.tanggal = p_tanggal
       and b.status in ('menunggu', 'dikonfirmasi');
end $$;

-- Hasil: {"id": 12, "kode": "A1B2C3"} jika berhasil, atau {"error": "pesan"}.
-- p_jumlah_orang = 1 : booking biasa.  >= 2 : patungan (kode dibuat otomatis).
drop function if exists public.buat_booking(bigint, text, integer, integer, text);
create or replace function public.buat_booking(
  p_id_lapangan  bigint,
  p_tanggal      text,
  p_mulai_menit  integer,
  p_durasi_jam   integer,
  p_catatan      text default '',
  p_jumlah_orang integer default 1
) returns json
language plpgsql security definer set search_path = public as $$
declare
  v_user       bigint    := public.id_pengguna();
  v_now        timestamp := public.now_wib();
  v_orang      integer   := coalesce(p_jumlah_orang, 1);
  v_patungan   boolean   := coalesce(p_jumlah_orang, 1) > 1;
  v_tgl        date;
  v_selesai    integer;
  v_mulai_at   timestamp;
  v_selesai_at timestamp;
  v_harga      integer;
  v_total      integer;
  v_aktif      integer;
  v_id         bigint;
  v_batas      timestamp;
  v_batas_dp   timestamp;
  v_batas_lunas timestamp;
  v_kode       text;
  v_dasar      integer;
  v_bagian     integer;
  v_nama       text;
  v_anggota    bigint;
begin
  if v_user is null then
    return json_build_object('error', 'Silakan login terlebih dahulu');
  end if;

  if v_orang < 1 or v_orang > 10 then
    return json_build_object('error', 'Jumlah orang patungan harus 1 sampai 10');
  end if;

  if p_durasi_jam < 1 or p_durasi_jam > 4
     or p_mulai_menit % 60 <> 0
     or p_mulai_menit < 480
     or p_mulai_menit + p_durasi_jam * 60 > 1500 then
    return json_build_object('error', 'Jam atau durasi tidak valid');
  end if;

  begin
    v_tgl := p_tanggal::date;
  exception when others then
    return json_build_object('error', 'Tanggal tidak valid');
  end;

  v_selesai    := p_mulai_menit + p_durasi_jam * 60;
  v_mulai_at   := v_tgl::timestamp + make_interval(mins => p_mulai_menit);
  v_selesai_at := v_tgl::timestamp + make_interval(mins => v_selesai);

  if v_mulai_at <= v_now then
    return json_build_object('error', 'Jam tersebut sudah lewat');
  end if;
  if v_tgl > v_now::date + 30 then
    return json_build_object('error', 'Booking maksimal 30 hari ke depan');
  end if;
  if v_patungan and v_mulai_at < v_now + interval '6 hours' then
    return json_build_object('error', 'Patungan hanya untuk jadwal minimal 6 jam dari sekarang');
  end if;

  -- Satu antrean per lapangan: cegah dua orang memesan jam yang sama bersamaan.
  perform pg_advisory_xact_lock(p_id_lapangan);
  perform public.perbarui_otomatis();

  select l.harga_per_jam into v_harga from public.lapangan l where l.id = p_id_lapangan;
  if not found then
    return json_build_object('error', 'Lapangan tidak ditemukan');
  end if;

  select count(*) into v_aktif
    from public.booking b
   where b.id_user = v_user
     and b.status in ('menunggu', 'dikonfirmasi')
     and b.selesai_at > public.fmt_waktu(v_now);
  if v_aktif >= 3 then
    return json_build_object('error', 'Maksimal 3 booking aktif sekaligus');
  end if;

  if exists (
    select 1 from public.booking b
     where b.id_lapangan = p_id_lapangan
       and b.tanggal = to_char(v_tgl, 'YYYY-MM-DD')
       and b.status in ('menunggu', 'dikonfirmasi')
       and b.mulai_menit < v_selesai
       and b.selesai_menit > p_mulai_menit
  ) then
    return json_build_object('error', 'Jam yang dipilih sudah dipesan, pilih jam lain');
  end if;

  v_total := v_harga * p_durasi_jam;

  if v_patungan then
    -- Tenggat DP: maks 24 jam, paling lambat 3 jam sebelum main.
    v_batas_dp    := least(v_now + interval '24 hours', v_mulai_at - interval '3 hours');
    v_batas_lunas := v_mulai_at - interval '2 hours';
    v_batas       := v_batas_dp;
    loop
      v_kode := upper(substr(md5(random()::text || clock_timestamp()::text), 1, 6));
      exit when not exists (select 1 from public.booking b where b.kode_patungan = v_kode);
    end loop;
  else
    v_batas := v_now + interval '60 minutes';
  end if;

  insert into public.booking (
    id_user, id_lapangan, tanggal, mulai_menit, selesai_menit, durasi_jam,
    tanggal_booking, status, status_bayar, total_harga, catatan, alasan,
    batas_konfirmasi, mulai_at, selesai_at,
    patungan, jumlah_orang, kode_patungan, batas_dp, batas_lunas
  ) values (
    v_user, p_id_lapangan, to_char(v_tgl, 'YYYY-MM-DD'), p_mulai_menit, v_selesai, p_durasi_jam,
    public.fmt_waktu(v_now), 'menunggu', 'belum_bayar', v_total,
    coalesce(p_catatan, ''), '',
    public.fmt_waktu(v_batas),
    public.fmt_waktu(v_mulai_at), public.fmt_waktu(v_selesai_at),
    v_patungan, v_orang, case when v_patungan then v_kode end,
    case when v_patungan then public.fmt_waktu(v_batas_dp) end,
    case when v_patungan then public.fmt_waktu(v_batas_lunas) end
  ) returning id into v_id;

  if v_patungan then
    -- Pembuat otomatis menjadi anggota pertama dan menanggung sisa pembulatan.
    v_dasar  := v_total / v_orang;
    v_bagian := v_total - v_dasar * (v_orang - 1);
    select u.nama into v_nama from public.users u where u.id = v_user;
    insert into public.patungan_anggota (id_booking, id_user, nama, tagihan, bergabung_at)
    values (v_id, v_user, v_nama, v_bagian, public.fmt_waktu(v_now))
    returning id into v_anggota;
    insert into public.patungan_bayar (id_anggota, id_booking, tahap, jumlah) values
      (v_anggota, v_id, 'dp', (v_bagian + 1) / 2),
      (v_anggota, v_id, 'pelunasan', v_bagian - (v_bagian + 1) / 2);
  end if;

  return json_build_object('id', v_id, 'kode', v_kode);
exception
  when exclusion_violation then
    return json_build_object('error', 'Jam yang dipilih sudah dipesan, pilih jam lain');
end $$;

-- Fungsi di bawah mengembalikan NULL jika berhasil, atau teks pesan error.
create or replace function public.tandai_sudah_bayar(p_id bigint) returns text
language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  perform public.perbarui_otomatis();
  if exists (select 1 from public.booking b where b.id = p_id and b.patungan) then
    return 'Booking patungan dibayar per orang lewat halaman Patungan';
  end if;
  update public.booking
     set status_bayar = 'menunggu_verifikasi',
         batas_konfirmasi = public.fmt_waktu(public.now_wib() + interval '60 minutes')
   where id = p_id
     and id_user = public.id_pengguna()
     and status = 'menunggu'
     and status_bayar = 'belum_bayar';
  get diagnostics n = row_count;
  if n = 1 then return null; end if;
  return 'Booking sudah tidak bisa dibayar (kedaluwarsa atau sudah diproses)';
end $$;

create or replace function public.konfirmasi(p_id bigint) returns text
language plpgsql security definer set search_path = public as $$
declare
  v_status text;
  v_bayar  text;
begin
  if not public.adalah_admin() then
    return 'Hanya admin yang dapat menyetujui booking';
  end if;
  perform public.perbarui_otomatis();
  select b.status, b.status_bayar into v_status, v_bayar
    from public.booking b where b.id = p_id;
  if not found then return 'Booking tidak ditemukan'; end if;
  if exists (select 1 from public.booking b where b.id = p_id and b.patungan) then
    return 'Booking patungan dikonfirmasi otomatis setelah semua bagian lunas';
  end if;
  if v_status <> 'menunggu' then
    return 'Booking sudah tidak berstatus menunggu (mungkin kedaluwarsa)';
  end if;
  if v_bayar <> 'menunggu_verifikasi' then
    return 'Penyewa belum menandai pembayaran';
  end if;
  update public.booking set status = 'dikonfirmasi', status_bayar = 'lunas' where id = p_id;
  return null;
end $$;

create or replace function public.tolak(p_id bigint, p_alasan text) returns text
language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  if not public.adalah_admin() then
    return 'Hanya admin yang dapat menolak booking';
  end if;
  perform public.perbarui_otomatis();
  update public.booking set status = 'ditolak', alasan = coalesce(p_alasan, '')
   where id = p_id and status = 'menunggu';
  get diagnostics n = row_count;
  if n = 1 then return null; end if;
  return 'Booking sudah tidak berstatus menunggu';
end $$;

create or replace function public.batalkan(p_id bigint) returns text
language plpgsql security definer set search_path = public as $$
declare
  v_status   text;
  v_mulai_at text;
begin
  perform public.perbarui_otomatis();
  select b.status, b.mulai_at into v_status, v_mulai_at
    from public.booking b
   where b.id = p_id and b.id_user = public.id_pengguna();
  if not found then return 'Booking tidak ditemukan'; end if;
  if exists (select 1 from public.patungan_bayar pb
              where pb.id_booking = p_id and pb.status = 'lunas') then
    return 'Sudah ada pembayaran patungan yang terverifikasi. Hubungi admin untuk pembatalan dan pengembalian dana';
  end if;

  if v_status = 'dikonfirmasi' then
    if public.now_wib() > (v_mulai_at::timestamp - interval '2 hours') then
      return 'Booking yang sudah dikonfirmasi hanya bisa dibatalkan minimal 2 jam sebelum main';
    end if;
  elsif v_status <> 'menunggu' then
    return 'Booking ini tidak bisa dibatalkan';
  end if;

  update public.booking set status = 'dibatalkan', alasan = 'Dibatalkan penyewa' where id = p_id;
  return null;
end $$;

create or replace function public.ringkasan() returns json
language plpgsql security definer set search_path = public as $$
begin
  if not public.adalah_admin() then
    raise exception 'Akses ditolak';
  end if;
  perform public.perbarui_otomatis();
  return json_build_object(
    'lapangan',     (select count(*) from public.lapangan),
    'penyewa',      (select count(*) from public.users where role = 'user'),
    'booking',      (select count(*) from public.booking),
    'pendapatan',   (select coalesce(sum(total_harga), 0) from public.booking
                      where status in ('dikonfirmasi', 'selesai') and status_bayar = 'lunas'),
    'menunggu',     (select count(*) from public.booking where status = 'menunggu'),
    'dikonfirmasi', (select count(*) from public.booking where status = 'dikonfirmasi'),
    'ditolak',      (select count(*) from public.booking where status = 'ditolak'),
    'dibatalkan',   (select count(*) from public.booking where status = 'dibatalkan'),
    'kedaluwarsa',  (select count(*) from public.booking where status = 'kedaluwarsa'),
    'selesai',      (select count(*) from public.booking where status = 'selesai')
  );
end $$;

-- ---- Fungsi sparing ----
-- Menormalkan nomor WA: 0812.. / 812.. / +62812.. -> 62812..; NULL jika tidak valid.
create or replace function public.normalisasi_wa(p text) returns text
language plpgsql immutable as $$
declare
  d text := regexp_replace(coalesce(p, ''), '\D', '', 'g');
begin
  if d like '0%' then
    d := '62' || substr(d, 2);
  elsif d like '8%' then
    d := '62' || d;
  end if;
  if d not like '62%' or length(d) < 10 or length(d) > 15 then
    return null;
  end if;
  return d;
end $$;

-- Hasil: {"id": 5} jika berhasil, atau {"error": "pesan"}.
create or replace function public.buat_sparing(
  p_nama_tim    text,
  p_wa          text,
  p_id_jenis    bigint,
  p_id_lapangan bigint,
  p_tanggal     text,
  p_mulai_menit integer,
  p_level       text,
  p_catatan     text default ''
) returns json
language plpgsql security definer set search_path = public as $$
declare
  v_user     bigint    := public.id_pengguna();
  v_now      timestamp := public.now_wib();
  v_wa       text      := public.normalisasi_wa(p_wa);
  v_nama     text      := trim(coalesce(p_nama_tim, ''));
  v_tgl      date;
  v_mulai_at timestamp;
  v_aktif    integer;
  v_id       bigint;
begin
  if v_user is null then
    return json_build_object('error', 'Silakan login terlebih dahulu');
  end if;
  if length(v_nama) < 2 or length(v_nama) > 40 then
    return json_build_object('error', 'Nama tim harus 2-40 karakter');
  end if;
  if v_wa is null then
    return json_build_object('error', 'Nomor WhatsApp tidak valid (contoh: 081234567890)');
  end if;
  if p_level is null or p_level not in ('Santai', 'Menengah', 'Kompetitif') then
    return json_build_object('error', 'Level tidak valid');
  end if;
  if not exists (select 1 from public.jenis_olahraga j where j.id = p_id_jenis) then
    return json_build_object('error', 'Jenis olahraga tidak ditemukan');
  end if;
  if p_id_lapangan is not null
     and not exists (select 1 from public.lapangan l where l.id = p_id_lapangan) then
    return json_build_object('error', 'Lapangan tidak ditemukan');
  end if;
  if p_mulai_menit % 60 <> 0 or p_mulai_menit < 480 or p_mulai_menit > 1440 then
    return json_build_object('error', 'Jam tidak valid');
  end if;

  begin
    v_tgl := p_tanggal::date;
  exception when others then
    return json_build_object('error', 'Tanggal tidak valid');
  end;

  v_mulai_at := v_tgl::timestamp + make_interval(mins => p_mulai_menit);
  if v_mulai_at <= v_now then
    return json_build_object('error', 'Waktu sparing sudah lewat');
  end if;
  if v_tgl > v_now::date + 30 then
    return json_build_object('error', 'Maksimal 30 hari ke depan');
  end if;

  perform public.perbarui_otomatis();
  select count(*) into v_aktif
    from public.sparing sp
   where sp.id_user_a = v_user and sp.status in ('terbuka', 'menunggu', 'cocok');
  if v_aktif >= 3 then
    return json_build_object('error', 'Maksimal 3 postingan sparing aktif sekaligus');
  end if;

  insert into public.sparing (
    id_user_a, nama_tim_a, wa_a, id_jenis, id_lapangan, tanggal, mulai_menit,
    mulai_at, level, catatan, status, dibuat_at
  ) values (
    v_user, v_nama, v_wa, p_id_jenis, p_id_lapangan, to_char(v_tgl, 'YYYY-MM-DD'), p_mulai_menit,
    public.fmt_waktu(v_mulai_at), p_level, left(coalesce(p_catatan, ''), 300), 'terbuka',
    public.fmt_waktu(v_now)
  ) returning id into v_id;

  return json_build_object('id', v_id);
end $$;

-- Fungsi di bawah mengembalikan NULL jika berhasil, atau teks pesan error.
-- Tim B menantang postingan yang masih terbuka.
create or replace function public.tantang_sparing(p_id bigint, p_nama_tim text, p_wa text)
returns text
language plpgsql security definer set search_path = public as $$
declare
  v_user bigint := public.id_pengguna();
  v_wa   text   := public.normalisasi_wa(p_wa);
  v_nama text   := trim(coalesce(p_nama_tim, ''));
  v_sp   public.sparing%rowtype;
begin
  if v_user is null then return 'Silakan login terlebih dahulu'; end if;
  if length(v_nama) < 2 or length(v_nama) > 40 then return 'Nama tim harus 2-40 karakter'; end if;
  if v_wa is null then return 'Nomor WhatsApp tidak valid (contoh: 081234567890)'; end if;

  perform public.perbarui_otomatis();
  select * into v_sp from public.sparing where id = p_id for update;
  if not found then return 'Postingan tidak ditemukan'; end if;
  if v_sp.id_user_a = v_user then return 'Tidak bisa menantang postingan tim sendiri'; end if;
  if v_sp.status <> 'terbuka' then return 'Postingan ini sudah tidak menerima tantangan'; end if;

  insert into public.sparing_lawan (id_sparing, id_user, nama_tim, wa)
  values (p_id, v_user, v_nama, v_wa);
  update public.sparing set status = 'menunggu' where id = p_id;
  return null;
end $$;

create or replace function public.terima_sparing(p_id bigint) returns text
language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  perform public.perbarui_otomatis();
  update public.sparing set status = 'cocok'
   where id = p_id and id_user_a = public.id_pengguna() and status = 'menunggu';
  get diagnostics n = row_count;
  if n = 1 then return null; end if;
  return 'Tantangan sudah tidak bisa diterima';
end $$;

-- Tim A menolak tantangan: postingan kembali terbuka untuk tim lain.
create or replace function public.tolak_tantangan(p_id bigint) returns text
language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  perform public.perbarui_otomatis();
  update public.sparing set status = 'terbuka'
   where id = p_id and id_user_a = public.id_pengguna() and status = 'menunggu';
  get diagnostics n = row_count;
  if n <> 1 then return 'Tidak ada tantangan yang bisa ditolak'; end if;
  delete from public.sparing_lawan where id_sparing = p_id;
  return null;
end $$;

-- Tim B menarik kembali tantangannya sebelum dijawab.
create or replace function public.batalkan_tantangan(p_id bigint) returns text
language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  if not exists (select 1 from public.sparing_lawan w
                  where w.id_sparing = p_id and w.id_user = public.id_pengguna()) then
    return 'Tantangan tidak ditemukan';
  end if;
  update public.sparing set status = 'terbuka' where id = p_id and status = 'menunggu';
  get diagnostics n = row_count;
  if n <> 1 then return 'Tantangan sudah diproses oleh tim pembuat postingan'; end if;
  delete from public.sparing_lawan where id_sparing = p_id;
  return null;
end $$;

-- Tim A membatalkan postingannya sendiri.
create or replace function public.batal_sparing(p_id bigint) returns text
language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  update public.sparing set status = 'batal'
   where id = p_id and id_user_a = public.id_pengguna()
     and status in ('terbuka', 'menunggu', 'cocok');
  get diagnostics n = row_count;
  if n = 1 then return null; end if;
  return 'Postingan ini tidak bisa dibatalkan';
end $$;

-- ---- Fungsi patungan ----
-- Apakah pengguna login adalah anggota patungan booking ini. Dibuat SECURITY DEFINER
-- agar kebijakan RLS tidak memanggil dirinya sendiri (rekursi).
create or replace function public.adalah_anggota(p_id_booking bigint) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.patungan_anggota a
     where a.id_booking = p_id_booking and a.id_user = public.id_pengguna()
  )
$$;

-- Ringkasan booking dari kode (sebelum bergabung). Hasil: json atau {"error": "..."}.
create or replace function public.info_patungan(p_kode text) returns json
language plpgsql security definer set search_path = public as $$
declare
  v_user   bigint := public.id_pengguna();
  v_b      record;
  v_terisi integer;
begin
  if v_user is null then
    return json_build_object('error', 'Silakan login terlebih dahulu');
  end if;
  perform public.perbarui_otomatis();
  select b.id, b.tanggal, b.mulai_menit, b.selesai_menit, b.total_harga, b.jumlah_orang,
         b.status, b.batas_dp, l.nama as nama_lapangan, u.nama as nama_pembuat
    into v_b
    from public.booking b
    join public.lapangan l on l.id = b.id_lapangan
    join public.users u on u.id = b.id_user
   where b.patungan and b.kode_patungan = upper(trim(coalesce(p_kode, '')));
  if not found then
    return json_build_object('error', 'Kode patungan tidak ditemukan');
  end if;
  select count(*) into v_terisi from public.patungan_anggota a where a.id_booking = v_b.id;
  return json_build_object(
    'id_booking',   v_b.id,
    'lapangan',     v_b.nama_lapangan,
    'pembuat',      v_b.nama_pembuat,
    'tanggal',      v_b.tanggal,
    'mulai_menit',  v_b.mulai_menit,
    'selesai_menit', v_b.selesai_menit,
    'total',        v_b.total_harga,
    'jumlah_orang', v_b.jumlah_orang,
    'terisi',       v_terisi,
    'tagihan',      v_b.total_harga / v_b.jumlah_orang,
    'status',       v_b.status,
    'batas_dp',     v_b.batas_dp,
    'sudah_gabung', exists (select 1 from public.patungan_anggota a
                             where a.id_booking = v_b.id and a.id_user = v_user)
  );
end $$;

-- Hasil: {"id_booking": 7} atau {"error": "..."}.
create or replace function public.gabung_patungan(p_kode text) returns json
language plpgsql security definer set search_path = public as $$
declare
  v_user    bigint := public.id_pengguna();
  v_b       public.booking%rowtype;
  v_terisi  integer;
  v_tagihan integer;
  v_nama    text;
  v_anggota bigint;
begin
  if v_user is null then
    return json_build_object('error', 'Silakan login terlebih dahulu');
  end if;
  perform public.perbarui_otomatis();

  select * into v_b from public.booking
   where patungan and kode_patungan = upper(trim(coalesce(p_kode, ''))) for update;
  if not found then
    return json_build_object('error', 'Kode patungan tidak ditemukan');
  end if;
  if v_b.status <> 'menunggu' then
    return json_build_object('error', 'Patungan ini sudah tidak menerima anggota');
  end if;
  if exists (select 1 from public.patungan_anggota a
              where a.id_booking = v_b.id and a.id_user = v_user) then
    return json_build_object('error', 'Kamu sudah tergabung di patungan ini');
  end if;
  select count(*) into v_terisi from public.patungan_anggota a where a.id_booking = v_b.id;
  if v_terisi >= v_b.jumlah_orang then
    return json_build_object('error', 'Patungan sudah penuh');
  end if;

  v_tagihan := v_b.total_harga / v_b.jumlah_orang;
  select u.nama into v_nama from public.users u where u.id = v_user;
  insert into public.patungan_anggota (id_booking, id_user, nama, tagihan, bergabung_at)
  values (v_b.id, v_user, v_nama, v_tagihan, public.fmt_waktu(public.now_wib()))
  returning id into v_anggota;
  insert into public.patungan_bayar (id_anggota, id_booking, tahap, jumlah) values
    (v_anggota, v_b.id, 'dp', (v_tagihan + 1) / 2),
    (v_anggota, v_b.id, 'pelunasan', v_tagihan - (v_tagihan + 1) / 2);

  return json_build_object('id_booking', v_b.id);
exception
  when unique_violation then
    return json_build_object('error', 'Kamu sudah tergabung di patungan ini');
end $$;

-- Fungsi di bawah mengembalikan NULL jika berhasil, atau teks pesan error.
create or replace function public.keluar_patungan(p_id_booking bigint) returns text
language plpgsql security definer set search_path = public as $$
declare
  v_user bigint := public.id_pengguna();
  v_b    record;
  v_aid  bigint;
begin
  perform public.perbarui_otomatis();
  select b.id_user, b.status into v_b
    from public.booking b where b.id = p_id_booking and b.patungan;
  if not found then return 'Booking tidak ditemukan'; end if;
  if v_b.id_user = v_user then
    return 'Pembuat patungan tidak bisa keluar. Batalkan booking jika tidak jadi';
  end if;
  select a.id into v_aid from public.patungan_anggota a
   where a.id_booking = p_id_booking and a.id_user = v_user;
  if not found then return 'Kamu bukan anggota patungan ini'; end if;
  if v_b.status <> 'menunggu' then return 'Patungan sudah tidak bisa ditinggalkan'; end if;
  if exists (select 1 from public.patungan_bayar pb
              where pb.id_anggota = v_aid and pb.status <> 'belum_bayar') then
    return 'Kamu sudah membayar. Hubungi admin jika ingin keluar';
  end if;
  delete from public.patungan_anggota where id = v_aid;
  return null;
end $$;

-- Anggota menandai bahwa ia sudah membayar satu tahap (DP atau pelunasan).
create or replace function public.tandai_bayar_tahap(p_id_bayar bigint) returns text
language plpgsql security definer set search_path = public as $$
declare
  v_user bigint := public.id_pengguna();
  v_pb   record;
  v_st   text;
  v_dp   text;
begin
  perform public.perbarui_otomatis();
  select pb.id, pb.id_booking, pb.id_anggota, pb.tahap, pb.status, a.id_user
    into v_pb
    from public.patungan_bayar pb
    join public.patungan_anggota a on a.id = pb.id_anggota
   where pb.id = p_id_bayar;
  if not found then return 'Tagihan tidak ditemukan'; end if;
  if v_user is null or v_pb.id_user <> v_user then return 'Ini bukan tagihan kamu'; end if;

  select b.status into v_st from public.booking b where b.id = v_pb.id_booking;
  if v_st <> 'menunggu' then
    return 'Booking sudah tidak menerima pembayaran (kedaluwarsa atau sudah diproses)';
  end if;
  if v_pb.status <> 'belum_bayar' then return 'Tagihan ini sudah ditandai dibayar'; end if;

  if v_pb.tahap = 'pelunasan' then
    select p2.status into v_dp from public.patungan_bayar p2
     where p2.id_anggota = v_pb.id_anggota and p2.tahap = 'dp';
    if v_dp = 'belum_bayar' then return 'Bayar DP terlebih dahulu'; end if;
  end if;

  update public.patungan_bayar
     set status = 'menunggu_verifikasi', ditandai_at = public.fmt_waktu(public.now_wib())
   where id = p_id_bayar;
  return null;
end $$;

-- ADMIN: verifikasi satu pembayaran, lalu hitung milestone bersama.
--   50% terkumpul  -> jam diamankan, tenggat diperpanjang sampai batas pelunasan.
--   100% terkumpul -> booking otomatis dikonfirmasi dan lunas.
create or replace function public.verifikasi_bayar(p_id_bayar bigint) returns text
language plpgsql security definer set search_path = public as $$
declare
  v_pb     record;
  v_b      public.booking%rowtype;
  v_kumpul integer;
begin
  if not public.adalah_admin() then
    return 'Hanya admin yang dapat memverifikasi pembayaran';
  end if;
  perform public.perbarui_otomatis();

  select pb.id, pb.id_booking, pb.status into v_pb
    from public.patungan_bayar pb where pb.id = p_id_bayar;
  if not found then return 'Tagihan tidak ditemukan'; end if;

  select * into v_b from public.booking where id = v_pb.id_booking for update;
  if v_b.status <> 'menunggu' then
    return 'Booking sudah tidak berstatus menunggu (mungkin kedaluwarsa)';
  end if;
  if v_pb.status <> 'menunggu_verifikasi' then
    return 'Pembayaran ini belum ditandai dibayar oleh penyewa';
  end if;

  update public.patungan_bayar
     set status = 'lunas', diverifikasi_at = public.fmt_waktu(public.now_wib())
   where id = p_id_bayar;

  select coalesce(sum(pb.jumlah), 0) into v_kumpul
    from public.patungan_bayar pb
   where pb.id_booking = v_b.id and pb.status = 'lunas';
  update public.booking set terkumpul = v_kumpul where id = v_b.id;

  if not v_b.dp_tercapai and v_kumpul * 2 >= v_b.total_harga then
    update public.booking
       set dp_tercapai = true, batas_konfirmasi = v_b.batas_lunas
     where id = v_b.id;
  end if;

  if v_kumpul >= v_b.total_harga then
    update public.booking
       set status = 'dikonfirmasi', status_bayar = 'lunas', dp_tercapai = true
     where id = v_b.id;
  end if;
  return null;
end $$;

-- ADMIN: pembayaran tidak ditemukan/tidak sesuai -> kembali ke "belum bayar".
create or replace function public.tolak_bayar(p_id_bayar bigint) returns text
language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  if not public.adalah_admin() then
    return 'Hanya admin yang dapat menolak pembayaran';
  end if;
  update public.patungan_bayar
     set status = 'belum_bayar', ditandai_at = null
   where id = p_id_bayar and status = 'menunggu_verifikasi';
  get diagnostics n = row_count;
  if n = 1 then return null; end if;
  return 'Tidak ada pembayaran yang bisa ditolak';
end $$;

-- ---------------------------------------------------------------------
-- 4. KEAMANAN (Row Level Security)
-- ---------------------------------------------------------------------
alter table public.users          enable row level security;
alter table public.jenis_olahraga enable row level security;
alter table public.lapangan       enable row level security;
alter table public.booking        enable row level security;
alter table public.pengaturan     enable row level security;

drop policy if exists users_baca on public.users;
create policy users_baca on public.users for select to authenticated
  using (auth_id = auth.uid() or public.adalah_admin());

drop policy if exists jenis_baca on public.jenis_olahraga;
create policy jenis_baca on public.jenis_olahraga for select to anon, authenticated
  using (true);

drop policy if exists lapangan_baca on public.lapangan;
create policy lapangan_baca on public.lapangan for select to anon, authenticated
  using (true);
drop policy if exists lapangan_tambah on public.lapangan;
create policy lapangan_tambah on public.lapangan for insert to authenticated
  with check (public.adalah_admin());
drop policy if exists lapangan_ubah on public.lapangan;
create policy lapangan_ubah on public.lapangan for update to authenticated
  using (public.adalah_admin()) with check (public.adalah_admin());
drop policy if exists lapangan_hapus on public.lapangan;
create policy lapangan_hapus on public.lapangan for delete to authenticated
  using (public.adalah_admin());

-- Booking hanya bisa DIBACA langsung (milik sendiri / semua jika admin).
-- Menulis booking hanya lewat fungsi di atas, jadi tidak ada policy insert/update/delete.
drop policy if exists booking_baca on public.booking;
create policy booking_baca on public.booking for select to authenticated
  using (
    id_user = public.id_pengguna()
    or public.adalah_admin()
    or (patungan and public.adalah_anggota(id))   -- anggota patungan ikut bisa melihat
  );

drop policy if exists pengaturan_baca on public.pengaturan;
create policy pengaturan_baca on public.pengaturan for select to authenticated
  using (true);
drop policy if exists pengaturan_tambah on public.pengaturan;
create policy pengaturan_tambah on public.pengaturan for insert to authenticated
  with check (public.adalah_admin());
drop policy if exists pengaturan_ubah on public.pengaturan;
create policy pengaturan_ubah on public.pengaturan for update to authenticated
  using (public.adalah_admin()) with check (public.adalah_admin());

-- Fungsi proses hanya boleh dipanggil pengguna yang sudah login.
revoke execute on function public.perbarui_otomatis()                          from public, anon;
revoke execute on function public.jam_terpakai(bigint, text)                   from public, anon;
revoke execute on function public.buat_booking(bigint, text, integer, integer, text, integer) from public, anon;
revoke execute on function public.tandai_sudah_bayar(bigint)                   from public, anon;
revoke execute on function public.konfirmasi(bigint)                           from public, anon;
revoke execute on function public.tolak(bigint, text)                          from public, anon;
revoke execute on function public.batalkan(bigint)                             from public, anon;
revoke execute on function public.ringkasan()                                  from public, anon;
grant  execute on function public.perbarui_otomatis()                          to authenticated;
grant  execute on function public.jam_terpakai(bigint, text)                   to authenticated;
grant  execute on function public.buat_booking(bigint, text, integer, integer, text, integer) to authenticated;
grant  execute on function public.tandai_sudah_bayar(bigint)                   to authenticated;
grant  execute on function public.konfirmasi(bigint)                           to authenticated;
grant  execute on function public.tolak(bigint, text)                          to authenticated;
grant  execute on function public.batalkan(bigint)                             to authenticated;
grant  execute on function public.ringkasan()                                  to authenticated;

-- Sparing: semua pengguna login boleh membaca postingan. Menulis hanya lewat
-- fungsi di atas. Admin boleh menghapus postingan (moderasi).
alter table public.sparing       enable row level security;
alter table public.sparing_lawan enable row level security;

drop policy if exists sparing_baca on public.sparing;
create policy sparing_baca on public.sparing for select to authenticated
  using (true);
drop policy if exists sparing_hapus on public.sparing;
create policy sparing_hapus on public.sparing for delete to authenticated
  using (public.adalah_admin());

-- Data penantang (termasuk WA) hanya untuk: penantang itu sendiri, pembuat
-- postingan, dan admin.
drop policy if exists lawan_baca on public.sparing_lawan;
create policy lawan_baca on public.sparing_lawan for select to authenticated
  using (
    sparing_lawan.id_user = public.id_pengguna()
    or public.adalah_admin()
    or exists (select 1 from public.sparing s
                where s.id = sparing_lawan.id_sparing
                  and s.id_user_a = public.id_pengguna())
  );

revoke execute on function public.buat_sparing(text, text, bigint, bigint, text, integer, text, text) from public, anon;
revoke execute on function public.tantang_sparing(bigint, text, text) from public, anon;
revoke execute on function public.terima_sparing(bigint)              from public, anon;
revoke execute on function public.tolak_tantangan(bigint)             from public, anon;
revoke execute on function public.batalkan_tantangan(bigint)          from public, anon;
revoke execute on function public.batal_sparing(bigint)               from public, anon;
grant  execute on function public.buat_sparing(text, text, bigint, bigint, text, integer, text, text) to authenticated;
grant  execute on function public.tantang_sparing(bigint, text, text) to authenticated;
grant  execute on function public.terima_sparing(bigint)              to authenticated;
grant  execute on function public.tolak_tantangan(bigint)             to authenticated;
grant  execute on function public.batalkan_tantangan(bigint)          to authenticated;
grant  execute on function public.batal_sparing(bigint)               to authenticated;

-- Patungan: hanya anggota booking itu dan admin yang bisa melihat daftar anggota
-- dan status bayarnya. Menulis hanya lewat fungsi di atas.
alter table public.patungan_anggota enable row level security;
alter table public.patungan_bayar   enable row level security;

drop policy if exists anggota_baca on public.patungan_anggota;
create policy anggota_baca on public.patungan_anggota for select to authenticated
  using (public.adalah_anggota(id_booking) or public.adalah_admin());
drop policy if exists bayar_baca on public.patungan_bayar;
create policy bayar_baca on public.patungan_bayar for select to authenticated
  using (public.adalah_anggota(id_booking) or public.adalah_admin());

revoke execute on function public.info_patungan(text)        from public, anon;
revoke execute on function public.gabung_patungan(text)      from public, anon;
revoke execute on function public.keluar_patungan(bigint)    from public, anon;
revoke execute on function public.tandai_bayar_tahap(bigint) from public, anon;
revoke execute on function public.verifikasi_bayar(bigint)   from public, anon;
revoke execute on function public.tolak_bayar(bigint)        from public, anon;
grant  execute on function public.info_patungan(text)        to authenticated;
grant  execute on function public.gabung_patungan(text)      to authenticated;
grant  execute on function public.keluar_patungan(bigint)    to authenticated;
grant  execute on function public.tandai_bayar_tahap(bigint) to authenticated;
grant  execute on function public.verifikasi_bayar(bigint)   to authenticated;
grant  execute on function public.tolak_bayar(bigint)        to authenticated;

-- ---------------------------------------------------------------------
-- 5. DATA AWAL & SINKRONISASI AKUN (aman dijalankan ulang, tidak duplikat)
-- ---------------------------------------------------------------------
insert into public.jenis_olahraga (nama)
values ('Futsal'), ('Badminton'), ('Basket'), ('Voli'), ('Tenis')
on conflict (nama) do nothing;

-- Jika ada akun yang sudah dibuat di Authentication > Users sebelum schema.sql
-- dijalankan, buatkan profilnya di public.users tanpa menimbulkan duplikat.
insert into public.users (auth_id, nama, email, role)
select
  u.id,
  coalesce(nullif(trim(u.raw_user_meta_data ->> 'nama'), ''), split_part(u.email, '@', 1)),
  lower(u.email),
  'user'
from auth.users u
where u.email is not null
on conflict do nothing;

-- ---------------------------------------------------------------------
-- 6. JADIKAN SEBUAH AKUN SEBAGAI ADMIN (jalankan SETELAH akunnya dibuat)
-- ---------------------------------------------------------------------
-- a. Dashboard > Authentication > Users > Add user > Create new user
--    Email: admin@lapangan.com  |  Password: admin123  |  centang "Auto Confirm User"
-- b. Lalu jalankan baris di bawah (boleh dijalankan lagi kapan saja):
update public.users set role = 'admin' where email = 'admin@lapangan.com';
