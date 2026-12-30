// Model Sparing: postingan 'cari lawan' antara dua tim, berisi data tim A, tim B (penantang), jadwal, dan status.

import '../utils/constants.dart';

// Status postingan sparing. Alurnya: terbuka, lalu menunggu (ada tantangan), lalu cocok. Bisa juga batal atau kedaluwarsa.
class StatusSparing {
  static const terbuka = 'terbuka'; // menunggu tim lawan
  static const menunggu = 'menunggu'; // ada tantangan, belum dijawab tim A
  static const cocok = 'cocok'; // tantangan diterima
  static const batal = 'batal';
  static const kedaluwarsa = 'kedaluwarsa';

  static String label(String s) {
    switch (s) {
      case terbuka:
        return 'Terbuka';
      case menunggu:
        return 'Ada tantangan';
      case cocok:
        return 'Cocok';
      case batal:
        return 'Dibatalkan';
      case kedaluwarsa:
        return 'Kedaluwarsa';
      default:
        return s;
    }
  }
}

// Tingkat permainan yang dipilih tim saat membuat postingan.
class LevelSparing {
  static const semua = ['Santai', 'Menengah', 'Kompetitif'];
}

/// Satu postingan sparing antar 2 tim.
/// Tim A = pembuat postingan. Tim B = penantang (hanya terisi jika boleh dilihat
/// pengguna ini: tim A, tim B sendiri, atau admin).
class Sparing {
  final int id;
  final int idUserA;
  final String namaTimA;
  final String waA; // format 62xxxxxxxxxx
  final int idJenis;
  final String? namaJenis;
  final int? idLapangan;
  final String? namaLapangan;
  final String? alamatLapangan;
  final String tanggal; // yyyy-MM-dd
  final int mulaiMenit;
  final String level;
  final String catatan;
  final String status;
  final int? idUserB;
  final String? namaTimB;
  final String? waB;

  Sparing({
    required this.id,
    required this.idUserA,
    required this.namaTimA,
    required this.waA,
    required this.idJenis,
    this.namaJenis,
    this.idLapangan,
    this.namaLapangan,
    this.alamatLapangan,
    required this.tanggal,
    required this.mulaiMenit,
    required this.level,
    this.catatan = '',
    required this.status,
    this.idUserB,
    this.namaTimB,
    this.waB,
  });

  // Getter turunan: dihitung dari data yang sudah ada, tidak disimpan di database.
  bool get aktif =>
      status == StatusSparing.terbuka ||
      status == StatusSparing.menunggu ||
      status == StatusSparing.cocok;

  // Waktu nyata mulai main (gabungan tanggal dan menit), dipakai untuk membandingkan waktu.
  DateTime get waktuMulai => waktuDari(tanggal, mulaiMenit);

  // Membaca hasil query sparing. Data tim B (penantang) hanya terisi jika RLS mengizinkan.
  factory Sparing.fromMap(Map<String, Object?> m) => Sparing(
        id: (m['id'] as num).toInt(),
        idUserA: (m['id_user_a'] as num).toInt(),
        namaTimA: m['nama_tim_a'] as String,
        waA: m['wa_a'] as String,
        idJenis: (m['id_jenis'] as num).toInt(),
        namaJenis: m['nama_jenis'] as String?,
        idLapangan: (m['id_lapangan'] as num?)?.toInt(),
        namaLapangan: m['nama_lapangan'] as String?,
        alamatLapangan: m['alamat_lapangan'] as String?,
        tanggal: m['tanggal'] as String,
        mulaiMenit: (m['mulai_menit'] as num).toInt(),
        level: m['level'] as String,
        catatan: (m['catatan'] as String?) ?? '',
        status: m['status'] as String,
        idUserB: (m['id_user_b'] as num?)?.toInt(),
        namaTimB: m['nama_tim_b'] as String?,
        waB: m['wa_b'] as String?,
      );
}

const _hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
];

/// "2026-12-12" -> "Sab, 12 Des 2026" (tanpa perlu inisialisasi locale).
String fmtTanggalIndo(String tanggal) {
  final d = DateTime.parse(tanggal);
  return '${_hari[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1]} ${d.year}';
}
