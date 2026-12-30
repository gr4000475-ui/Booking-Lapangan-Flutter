// Konstanta dan aturan bisnis: role, status booking dan pembayaran, jam operasional, serta fungsi bantu waktu dan rupiah.

import 'package:intl/intl.dart';

// Role pengguna. admin = pengelola lapangan, user = penyewa.
class Role {
  static const admin = 'admin';
  static const user = 'user';
}

/// Status booking.
/// menunggu      : diajukan penyewa, belum diputuskan admin (JAM TERBLOKIR sementara)
/// dikonfirmasi  : disetujui admin (jam terblokir)
/// ditolak       : ditolak admin (jam terbuka lagi)
/// dibatalkan    : dibatalkan penyewa (jam terbuka lagi)
/// kedaluwarsa   : tidak dibayar / tidak dikonfirmasi tepat waktu (jam terbuka lagi)
/// selesai       : otomatis, setelah jam selesai lewat
class StatusBooking {
  static const menunggu = 'menunggu';
  static const dikonfirmasi = 'dikonfirmasi';
  static const ditolak = 'ditolak';
  static const dibatalkan = 'dibatalkan';
  static const kedaluwarsa = 'kedaluwarsa';
  static const selesai = 'selesai';

  static const semua = [
    menunggu,
    dikonfirmasi,
    ditolak,
    dibatalkan,
    kedaluwarsa,
    selesai,
  ];

  /// Status yang memblokir jam lapangan.
  static const memblokir = [menunggu, dikonfirmasi];
}

// Status pembayaran booking. Terpisah dari status booking.
class StatusBayar {
  static const belum = 'belum_bayar';
  static const menungguVerifikasi = 'menunggu_verifikasi';
  static const lunas = 'lunas';

  // Mengubah kode status menjadi teks yang ramah untuk ditampilkan.
  static String label(String s) {
    switch (s) {
      case belum:
        return 'Belum bayar';
      case menungguVerifikasi:
        return 'Menunggu verifikasi admin';
      case lunas:
        return 'Lunas';
      default:
        return s;
    }
  }
}

/// Semua aturan operasional ada di sini supaya mudah diubah di satu tempat.
class Operasional {
  /// Menit sejak 00:00 pada hari operasional. 1500 = 01:00 keesokan harinya.
  // Jam operasional lapangan, dihitung dalam menit sejak 00:00.
  static const buka = 8 * 60; // 08:00
  static const tutup = 25 * 60; // 01:00 (dini hari berikutnya)

  // Satu booking maksimal 4 jam.
  static const maksDurasiJam = 4;
  // Booking hanya bisa diajukan sampai 30 hari ke depan.
  static const maksHariKeDepan = 30;
  // Satu penyewa maksimal 3 booking aktif sekaligus.
  static const maksBookingAktif = 3;

  /// Batas waktu booking "menunggu" menahan jam sebelum otomatis kedaluwarsa.
  static const tahanMenit = 60;

  /// Tambahan waktu bagi admin untuk memverifikasi setelah penyewa menandai sudah bayar.
  static const perpanjangVerifikasiMenit = 60;

  /// Booking yang sudah dikonfirmasi hanya boleh dibatalkan penyewa sampai X jam sebelum main.
  // Booking yang sudah dikonfirmasi hanya bisa dibatalkan sampai 2 jam sebelum jam main.
  static const batasBatalJam = 2;

  /// true: admin baru bisa menyetujui setelah penyewa menandai sudah bayar.
  // Jika true, admin baru bisa menyetujui booking setelah penyewa menandai sudah bayar.
  static const wajibBayarSebelumKonfirmasi = true;
}

// Format angka menjadi Rupiah, contoh: Rp 50.000.
String rupiah(num nilai) =>
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0)
        .format(nilai);

/// 480 -> "08:00", 1500 -> "01:00" (dini hari berikutnya).
String fmtMenit(int menit) {
  final m = menit % 1440;
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}

/// Waktu nyata dari tanggal operasional (yyyy-MM-dd) + menit; menit > 1440 jatuh ke hari berikutnya.
DateTime waktuDari(String tanggal, int menit) {
  final d = DateTime.parse(tanggal);
  return DateTime(d.year, d.month, d.day).add(Duration(minutes: menit));
}

// Tanggal menjadi teks yyyy-MM-dd, format yang disimpan di database.
String fmtTanggal(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
// Tanggal dan jam menjadi teks yyyy-MM-dd HH:mm:ss, format kolom waktu di database.
String fmtDb(DateTime d) => DateFormat('yyyy-MM-dd HH:mm:ss').format(d);

/// Jam mulai yang valid untuk durasi tertentu: 08:00 ... (tutup - durasi).
bool jamMulaiValid(int mulaiMenit, int durasiJam) =>
    mulaiMenit % 60 == 0 &&
    durasiJam >= 1 &&
    durasiJam <= Operasional.maksDurasiJam &&
    mulaiMenit >= Operasional.buka &&
    mulaiMenit + durasiJam * 60 <= Operasional.tutup;

/// Dua rentang [mulai, selesai) pada hari operasional yang sama bentrok jika saling tumpang tindih.
bool bentrok(int mulaiA, int selesaiA, int mulaiB, int selesaiB) =>
    mulaiA < selesaiB && selesaiA > mulaiB;
