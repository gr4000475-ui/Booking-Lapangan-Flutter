// Lapisan data (repository). Semua pemanggilan ke Supabase ada di file ini, sehingga layar tidak berhubungan langsung dengan database.

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import '../models/user.dart';
import '../models/lapangan.dart';
import '../models/booking.dart';
import '../models/sparing.dart';
import '../models/patungan.dart';
import '../utils/constants.dart';

/// Lapisan data. Sebelumnya SQLite lokal, sekarang Supabase (PostgreSQL online).
/// Nama dan bentuk fungsi dipertahankan agar layar-layar tidak perlu diubah.
///
/// Aturan bisnis yang butuh konsistensi (cek bentrok, batas 3 booking aktif,
/// kedaluwarsa, setujui/tolak/batal) dijalankan di server lewat fungsi SQL
/// pada supabase/schema.sql, bukan di aplikasi.
class DbHelper {
  DbHelper._();
  // Singleton: hanya ada satu DbHelper, dipanggil lewat DbHelper.instance.
  static final DbHelper instance = DbHelper._();

  SupabaseClient get _c => Supabase.instance.client;

  /// Teks error yang ramah untuk ditampilkan ke pengguna.
  // Error dari server (PostgrestException) dipakai pesannya apa adanya. Error jaringan diganti pesan umum.
  static String pesanError(Object e) {
    if (e is PostgrestException) return e.message;
    return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
  }

  // Mengubah hasil Supabase (List dinamis) menjadi List<Map> yang aman dipakai.
  List<Map<String, Object?>> _rows(dynamic r) => (r as List)
      .map((e) => Map<String, Object?>.from(e as Map))
      .toList();

  /// Dipanggil saat aplikasi dibuka: memastikan server dan tabel bisa dijangkau.
  Future<void> periksaKoneksi() async {
    await _c.from('jenis_olahraga').select('id').limit(1);
  }

  // ---------- USER ----------
  /// Profil milik akun yang sedang login (dibuat otomatis oleh trigger di database).
  Future<User?> getProfilSaya() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) return null;
    final r =
        // Ambil baris users yang auth_id-nya sama dengan akun yang sedang login.
        await _c.from('users').select().eq('auth_id', uid).maybeSingle();
    if (r == null) return null;
    return User.fromMap({...r, 'password': ''});
  }

  // ---------- REFERENSI ----------
  Future<List<Map<String, Object?>>> getJenis() async {
    try {
      return _rows(await _c.from('jenis_olahraga').select().order('nama'));
    } catch (e) {
      debugPrint('getJenis gagal: $e');
      return [];
    }
  }

  // ---------- LAPANGAN ----------
  // Helper: menggabungkan data lapangan dengan nama jenis olahraga hasil JOIN.
  Lapangan _lap(Map<String, Object?> m) {
    final j = m['jenis_olahraga'];
    return Lapangan.fromMap({...m, 'nama_jenis': j is Map ? j['nama'] : null});
  }

  Future<List<Lapangan>> getLapangan({String keyword = '', int? idJenis}) async {
    try {
      // Query dasar. select('*, jenis_olahraga(nama)') mengambil nama jenis lewat JOIN.
      var q = _c.from('lapangan').select('*, jenis_olahraga(nama)');
      if (idJenis != null) q = q.eq('id_jenis', idJenis);
      final rows = _rows(await q.order('nama'));
      // Pencarian nama lapangan atau jenis dilakukan di aplikasi, tanpa membedakan huruf besar dan kecil.
      final kata = keyword.trim().toLowerCase();
      return rows
          .map(_lap)
          .where((l) =>
              kata.isEmpty ||
              l.nama.toLowerCase().contains(kata) ||
              (l.namaJenis ?? '').toLowerCase().contains(kata))
          .toList();
    } catch (e) {
      debugPrint('getLapangan gagal: $e');
      return [];
    }
  }

  Future<Lapangan?> getLapanganById(int id) async {
    try {
      final r = await _c
          .from('lapangan')
          .select('*, jenis_olahraga(nama)')
          .eq('id', id)
          .maybeSingle();
      return r == null ? null : _lap(Map<String, Object?>.from(r));
    } catch (e) {
      debugPrint('getLapanganById gagal: $e');
      return null;
    }
  }

  /// Melempar exception jika gagal (ditangkap di layar form).
  Future<int> insertLapangan(Lapangan l) async {
    final r = await _c
        .from('lapangan')
        .insert(l.toMap()..remove('id'))
        .select('id')
        .single();
    return (r['id'] as num).toInt();
  }

  Future<int> updateLapangan(Lapangan l) async {
    await _c.from('lapangan').update(l.toMap()..remove('id')).eq('id', l.id!);
    return 1;
  }

  /// false jika lapangan sudah pernah dibooking
  Future<bool> deleteLapangan(int id) async {
    try {
      final ada = await _c
          .from('booking')
          .select('id')
          .eq('id_lapangan', id)
          .limit(1);
      // Lapangan yang sudah pernah dibooking tidak boleh dihapus, supaya riwayat tidak rusak.
      if ((ada as List).isNotEmpty) return false;
      await _c.from('lapangan').delete().eq('id', id);
      return true;
    } on PostgrestException catch (e) {
      // Kode 23503 adalah error PostgreSQL 'foreign key violation', artinya data masih dipakai tabel lain.
      if (e.code == '23503') return false; // masih dipakai tabel booking
      rethrow;
    }
  }

  // ---------- BOOKING ----------
  // Helper: menggabungkan data booking dengan nama user dan nama lapangan hasil JOIN.
  Booking _bk(Map<String, Object?> m) {
    final u = m['users'];
    final l = m['lapangan'];
    return Booking.fromMap({
      ...m,
      'nama_user': u is Map ? u['nama'] : null,
      'nama_lapangan': l is Map ? l['nama'] : null,
    });
  }

  /// Meminta server melepas jam yang tidak jadi dipakai dan menandai booking selesai.
  Future<void> _perbarui() async {
    try {
      // Fungsi SQL: melepas booking menunggu yang kedaluwarsa dan menandai booking yang sudah lewat jam selesai.
      await _c.rpc('perbarui_otomatis');
    } catch (e) {
      debugPrint('perbarui_otomatis gagal: $e');
    }
  }

  /// Jam mulai (menit) yang sudah terpakai pada tanggal tertentu.
  Future<Set<int>> jamTerpakai(int idLapangan, String tanggal) async {
    try {
      // Ambil jam yang sudah dipakai dari server, lalu ubah jadi daftar jam per 1 jam.
      final rows = _rows(await _c.rpc('jam_terpakai',
          params: {'p_id_lapangan': idLapangan, 'p_tanggal': tanggal}));
      final terpakai = <int>{};
      for (var m = Operasional.buka; m < Operasional.tutup; m += 60) {
        // Cek tiap jam: apakah bertabrakan dengan salah satu booking yang ada (fungsi bentrok di constants.dart).
        final dipakai = rows.any((r) => bentrok(m, m + 60,
            (r['m_mulai'] as num).toInt(), (r['m_selesai'] as num).toInt()));
        if (dipakai) terpakai.add(m);
      }
      return terpakai;
    } catch (e) {
      debugPrint('jamTerpakai gagal: $e');
      return {};
    }
  }

  /// Membuat booking. Mengembalikan (id, null) jika berhasil, atau (null, pesanError).
  /// Semua validasi dan pengecekan bentrok dilakukan server dalam satu transaksi.
  /// jumlahOrang >= 2 membuat booking patungan (kode patungan ikut dikembalikan).
  Future<({int? id, String? error, String? kode})> buatBooking({
    required int idUser,
    required int idLapangan,
    required String tanggal,
    required int mulaiMenit,
    required int durasiJam,
    String catatan = '',
    int jumlahOrang = 1,
  }) async {
    try {
      // Semua validasi (bentrok, batas booking aktif, jam valid) dijalankan di fungsi SQL buat_booking, dalam satu transaksi.
      final r = await _c.rpc('buat_booking', params: {
        'p_id_lapangan': idLapangan,
        'p_tanggal': tanggal,
        'p_mulai_menit': mulaiMenit,
        'p_durasi_jam': durasiJam,
        'p_catatan': catatan,
        'p_jumlah_orang': jumlahOrang,
      });
      final m = Map<String, Object?>.from(r as Map);
      if (m['error'] != null) {
        return (id: null, error: m['error'] as String, kode: null);
      }
      return (
        id: (m['id'] as num).toInt(),
        error: null,
        kode: m['kode'] as String?
      );
    } catch (e) {
      return (id: null, error: pesanError(e), kode: null);
    }
  }

  Future<Booking?> getBookingById(int id) async {
    try {
      await _perbarui();
      final r = await _c
          .from('booking')
          .select('*, users(nama), lapangan(nama)')
          .eq('id', id)
          .maybeSingle();
      return r == null ? null : _bk(Map<String, Object?>.from(r));
    } catch (e) {
      debugPrint('getBookingById gagal: $e');
      return null;
    }
  }

  /// idUser null = semua booking (admin); isi idUser = booking milik pengguna.
  /// Keamanan sebenarnya dijaga RLS: penyewa hanya bisa membaca booking miliknya.
  Future<List<Booking>> getBooking({int? idUser}) async {
    try {
      await _perbarui();
      var q = _c.from('booking').select('*, users(nama), lapangan(nama)');
      // RLS hanya mengembalikan booking miliknya atau patungan yang ia ikuti.
      // Filter: booking milik user ini, atau booking patungan. Keamanan akhirnya tetap dijaga RLS.
      if (idUser != null) q = q.or('id_user.eq.$idUser,patungan.eq.true');
      return _rows(await q.order('id', ascending: false)).map(_bk).toList();
    } catch (e) {
      debugPrint('getBooking gagal: $e');
      return [];
    }
  }

  // Helper: memanggil fungsi SQL yang mengembalikan teks. Null berarti sukses, teks berarti pesan error.
  Future<String?> _rpcTeks(String fn, Map<String, Object?> params) async {
    try {
      final r = await _c.rpc(fn, params: params);
      return r as String?;
    } catch (e) {
      return pesanError(e);
    }
  }

  /// Penyewa menandai sudah membayar lewat QR. Waktu verifikasi admin diperpanjang.
  Future<String?> tandaiSudahBayar(int idBooking, int idUser) =>
      _rpcTeks('tandai_sudah_bayar', {'p_id': idBooking});

  /// ADMIN: setujui booking. Hanya dari status "menunggu".
  Future<String?> konfirmasi(int idBooking) =>
      _rpcTeks('konfirmasi', {'p_id': idBooking});

  /// ADMIN: tolak booking "menunggu" dengan alasan. Jam otomatis terbuka lagi.
  Future<String?> tolak(int idBooking, String alasan) =>
      _rpcTeks('tolak', {'p_id': idBooking, 'p_alasan': alasan});

  /// PENYEWA: batalkan booking miliknya.
  Future<String?> batalkan(int idBooking, int idUser) =>
      _rpcTeks('batalkan', {'p_id': idBooking});

  // ---------- PATUNGAN ----------
  /// Anggota patungan beserta tagihan DP dan pelunasannya.
  Future<List<AnggotaPatungan>> getAnggotaPatungan(int idBooking) async {
    try {
      final rows = _rows(await _c
          .from('patungan_anggota')
          // JOIN: ambil anggota beserta tagihan DP dan pelunasannya sekaligus.
          .select('*, patungan_bayar(*)')
          .eq('id_booking', idBooking)
          .order('id'));
      return rows.map(AnggotaPatungan.fromMap).toList();
    } catch (e) {
      debugPrint('getAnggotaPatungan gagal: $e');
      return [];
    }
  }

  /// Ringkasan booking dari kode, sebelum bergabung.
  Future<({InfoPatungan? info, String? error})> infoPatungan(String kode) async {
    try {
      // Fungsi SQL info_patungan: ringkasan booking dari kode, dipakai sebelum user memutuskan bergabung.
      final r = await _c.rpc('info_patungan', params: {'p_kode': kode});
      final m = Map<String, Object?>.from(r as Map);
      if (m['error'] != null) return (info: null, error: m['error'] as String);
      return (info: InfoPatungan.fromMap(m), error: null);
    } catch (e) {
      return (info: null, error: pesanError(e));
    }
  }

  /// Bergabung ke patungan lewat kode. (idBooking, null) jika berhasil.
  Future<({int? idBooking, String? error})> gabungPatungan(String kode) async {
    try {
      // Fungsi SQL gabung_patungan: cek kode, cek kuota, lalu tambahkan user sebagai anggota.
      final r = await _c.rpc('gabung_patungan', params: {'p_kode': kode});
      final m = Map<String, Object?>.from(r as Map);
      if (m['error'] != null) {
        return (idBooking: null, error: m['error'] as String);
      }
      return (idBooking: (m['id_booking'] as num).toInt(), error: null);
    } catch (e) {
      return (idBooking: null, error: pesanError(e));
    }
  }

  Future<String?> keluarPatungan(int idBooking) =>
      _rpcTeks('keluar_patungan', {'p_id_booking': idBooking});

  /// Anggota menandai satu tahap (DP / pelunasan) sudah dibayar.
  Future<String?> tandaiBayarTahap(int idBayar) =>
      _rpcTeks('tandai_bayar_tahap', {'p_id_bayar': idBayar});

  /// ADMIN: verifikasi satu pembayaran. Milestone 50% / 100% dihitung di server.
  Future<String?> verifikasiBayar(int idBayar) =>
      _rpcTeks('verifikasi_bayar', {'p_id_bayar': idBayar});

  /// ADMIN: pembayaran tidak sesuai, kembali ke "belum bayar".
  Future<String?> tolakBayar(int idBayar) =>
      _rpcTeks('tolak_bayar', {'p_id_bayar': idBayar});

  // ---------- SPARING ----------
  // Kolom dan JOIN untuk query sparing. sparing_lawan ikut diambil, tapi RLS menyembunyikannya jika user tidak berhak.
  static const _pilihSparing =
      '*, jenis_olahraga(nama), lapangan(nama, alamat), sparing_lawan(id_user, nama_tim, wa)';

  // Helper: meratakan hasil JOIN sparing menjadi satu Map. Data tim B diambil dari baris pertama sparing_lawan.
  Sparing _sp(Map<String, Object?> m) {
    final j = m['jenis_olahraga'];
    final l = m['lapangan'];
    // Hanya ada jika boleh dilihat (RLS). Tahan jika dikembalikan sebagai list.
    final wRaw = m['sparing_lawan'];
    final w = wRaw is List ? (wRaw.isEmpty ? null : wRaw.first) : wRaw;
    return Sparing.fromMap({
      ...m,
      'nama_jenis': j is Map ? j['nama'] : null,
      'nama_lapangan': l is Map ? l['nama'] : null,
      'alamat_lapangan': l is Map ? l['alamat'] : null,
      'id_user_b': w is Map ? w['id_user'] : null,
      'nama_tim_b': w is Map ? w['nama_tim'] : null,
      'wa_b': w is Map ? w['wa'] : null,
    });
  }

  /// Semua postingan sparing (terdekat dulu). Penyaringan tab dilakukan di layar.
  Future<List<Sparing>> getSparing() async {
    try {
      await _perbarui();
      final rows = _rows(await _c
          .from('sparing')
          .select(_pilihSparing)
          .order('tanggal', ascending: true)
          .order('mulai_menit', ascending: true));
      return rows.map(_sp).toList();
    } catch (e) {
      debugPrint('getSparing gagal: $e');
      return [];
    }
  }

  Future<Sparing?> getSparingById(int id) async {
    try {
      await _perbarui();
      final r = await _c
          .from('sparing')
          .select(_pilihSparing)
          .eq('id', id)
          .maybeSingle();
      return r == null ? null : _sp(Map<String, Object?>.from(r));
    } catch (e) {
      debugPrint('getSparingById gagal: $e');
      return null;
    }
  }

  /// Tim A membuat postingan. (id, null) jika berhasil, atau (null, pesanError).
  Future<({int? id, String? error})> buatSparing({
    required String namaTim,
    required String wa,
    required int idJenis,
    int? idLapangan,
    required String tanggal,
    required int mulaiMenit,
    required String level,
    String catatan = '',
  }) async {
    try {
      // Fungsi SQL buat_sparing: membuat postingan baru dan mengecek jadwal tidak bentrok.
      final r = await _c.rpc('buat_sparing', params: {
        'p_nama_tim': namaTim,
        'p_wa': wa,
        'p_id_jenis': idJenis,
        'p_id_lapangan': idLapangan,
        'p_tanggal': tanggal,
        'p_mulai_menit': mulaiMenit,
        'p_level': level,
        'p_catatan': catatan,
      });
      final m = Map<String, Object?>.from(r as Map);
      if (m['error'] != null) return (id: null, error: m['error'] as String);
      return (id: (m['id'] as num).toInt(), error: null);
    } catch (e) {
      return (id: null, error: pesanError(e));
    }
  }

  /// Tim B menantang postingan yang masih terbuka.
  Future<String?> tantangSparing(int id, String namaTim, String wa) =>
      _rpcTeks('tantang_sparing',
          {'p_id': id, 'p_nama_tim': namaTim, 'p_wa': wa});

  /// Tim A menerima tantangan -> status "cocok".
  Future<String?> terimaSparing(int id) =>
      _rpcTeks('terima_sparing', {'p_id': id});

  /// Tim A menolak tantangan -> postingan terbuka lagi untuk tim lain.
  Future<String?> tolakTantangan(int id) =>
      _rpcTeks('tolak_tantangan', {'p_id': id});

  /// Tim B menarik tantangannya sebelum dijawab.
  Future<String?> batalkanTantangan(int id) =>
      _rpcTeks('batalkan_tantangan', {'p_id': id});

  /// Tim A membatalkan postingannya.
  Future<String?> batalSparing(int id) =>
      _rpcTeks('batal_sparing', {'p_id': id});

  /// ADMIN: hapus postingan (moderasi).
  Future<String?> hapusSparing(int id) async {
    try {
      await _c.from('sparing').delete().eq('id', id);
      return null;
    } catch (e) {
      return pesanError(e);
    }
  }

  // ---------- PENGATURAN (QRIS) ----------
  Future<String> getPengaturan(String kunci) async {
    try {
      final r = await _c
          .from('pengaturan')
          .select('nilai')
          .eq('kunci', kunci)
          .maybeSingle();
      return r == null ? '' : (r['nilai'] as String? ?? '');
    } catch (e) {
      debugPrint('getPengaturan gagal: $e');
      return '';
    }
  }

  Future<void> setPengaturan(String kunci, String nilai) async {
    // upsert = insert jika belum ada, update jika sudah ada. Dipakai untuk menyimpan teks QRIS toko.
    await _c.from('pengaturan').upsert({'kunci': kunci, 'nilai': nilai});
  }

  // ---------- RINGKASAN ADMIN ----------
  Future<Map<String, int>> ringkasan() async {
    final hasil = <String, int>{
      'lapangan': 0,
      'penyewa': 0,
      'booking': 0,
      'pendapatan': 0,
      for (final s in StatusBooking.semua) s: 0,
    };
    try {
      // Fungsi SQL ringkasan: angka untuk dashboard admin (jumlah booking, pendapatan, dan lain-lain).
      final r = Map<String, Object?>.from(await _c.rpc('ringkasan') as Map);
      // Salin hasil ke Map awal. Nilai yang null diubah menjadi 0 agar aman ditampilkan.
      for (final k in hasil.keys.toList()) {
        hasil[k] = (r[k] as num?)?.toInt() ?? 0;
      }
    } catch (e) {
      debugPrint('ringkasan gagal: $e');
    }
    return hasil;
  }
}
