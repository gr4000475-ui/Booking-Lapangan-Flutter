// Model Booking: satu pemesanan lapangan, termasuk status, pembayaran, dan data patungan.

import '../utils/constants.dart';

class Booking {
  final int? id;
  final int idUser;
  final int idLapangan;
  final String tanggal; // tanggal operasional yyyy-MM-dd
  // Jam disimpan sebagai menit sejak 00:00, supaya mudah dihitung. Contoh: 480 = 08:00. Lihat fmtMenit di constants.dart.
  final int mulaiMenit; // menit sejak 00:00 (1500 = 01:00 hari berikutnya)
  final int selesaiMenit;
  final int durasiJam;
  final String tanggalBooking; // waktu pengajuan
  // Status alur booking. Daftar lengkapnya ada di StatusBooking (constants.dart).
  final String status;
  // Status pembayaran, terpisah dari status booking. Lihat StatusBayar (constants.dart).
  final String statusBayar;
  final int totalHarga;
  final String catatan;
  final String alasan; // alasan ditolak / dibatalkan
  final String batasKonfirmasi; // yyyy-MM-dd HH:mm:ss
  final String mulaiAt;
  final String selesaiAt;

  // Hasil JOIN
  // Nama user dan nama lapangan diambil lewat JOIN. Tidak disimpan di tabel booking.
  final String? namaUser;
  final String? namaLapangan;

  // Patungan
  // Patungan: satu booking dibayar beberapa orang. Jika false, berarti booking biasa.
  final bool patungan;
  final int jumlahOrang;
  final String? kodePatungan;
  // Total pembayaran yang sudah diverifikasi admin. Dipakai untuk menghitung progres 50% dan 100%.
  final int terkumpul; // total pembayaran yang sudah diverifikasi admin
  final bool dpTercapai; // milestone 50% bersama
  final String? batasDp;
  final String? batasLunas;

  Booking({
    this.id,
    required this.idUser,
    required this.idLapangan,
    required this.tanggal,
    required this.mulaiMenit,
    required this.selesaiMenit,
    required this.durasiJam,
    required this.tanggalBooking,
    required this.status,
    required this.statusBayar,
    required this.totalHarga,
    required this.batasKonfirmasi,
    required this.mulaiAt,
    required this.selesaiAt,
    this.catatan = '',
    this.alasan = '',
    this.namaUser,
    this.namaLapangan,
    this.patungan = false,
    this.jumlahOrang = 1,
    this.kodePatungan,
    this.terkumpul = 0,
    this.dpTercapai = false,
    this.batasDp,
    this.batasLunas,
  });

  /// 0.0 - 1.0, untuk progress bar milestone bersama.
  // Persentase dana terkumpul (0 sampai 1) untuk progress bar. Dijepit (clamp) agar tidak lebih dari 100%.
  double get persenTerkumpul => totalHarga <= 0
      ? 0.0
      : (terkumpul / totalHarga).clamp(0.0, 1.0).toDouble();

  // Jam mulai dan selesai dalam format teks HH:mm untuk ditampilkan.
  String get jamMulai => fmtMenit(mulaiMenit);
  String get jamSelesai => fmtMenit(selesaiMenit);

  // Format kolom database untuk dikirim ke Supabase.
  Map<String, Object?> toMap() => {
        'id': id,
        'id_user': idUser,
        'id_lapangan': idLapangan,
        'tanggal': tanggal,
        'mulai_menit': mulaiMenit,
        'selesai_menit': selesaiMenit,
        'durasi_jam': durasiJam,
        'tanggal_booking': tanggalBooking,
        'status': status,
        'status_bayar': statusBayar,
        'total_harga': totalHarga,
        'catatan': catatan,
        'alasan': alasan,
        'batas_konfirmasi': batasKonfirmasi,
        'mulai_at': mulaiAt,
        'selesai_at': selesaiAt,
      };

  // Membaca hasil query booking. Kolom yang boleh kosong diberi nilai default.
  factory Booking.fromMap(Map<String, Object?> m) => Booking(
        id: m['id'] as int,
        idUser: m['id_user'] as int,
        idLapangan: m['id_lapangan'] as int,
        tanggal: m['tanggal'] as String,
        mulaiMenit: m['mulai_menit'] as int,
        selesaiMenit: m['selesai_menit'] as int,
        durasiJam: m['durasi_jam'] as int,
        tanggalBooking: m['tanggal_booking'] as String,
        status: m['status'] as String,
        statusBayar: m['status_bayar'] as String,
        totalHarga: m['total_harga'] as int,
        catatan: (m['catatan'] as String?) ?? '',
        alasan: (m['alasan'] as String?) ?? '',
        batasKonfirmasi: m['batas_konfirmasi'] as String,
        mulaiAt: m['mulai_at'] as String,
        selesaiAt: m['selesai_at'] as String,
        namaUser: m['nama_user'] as String?,
        namaLapangan: m['nama_lapangan'] as String?,
        patungan: (m['patungan'] as bool?) ?? false,
        jumlahOrang: (m['jumlah_orang'] as num?)?.toInt() ?? 1,
        kodePatungan: m['kode_patungan'] as String?,
        terkumpul: (m['terkumpul'] as num?)?.toInt() ?? 0,
        dpTercapai: (m['dp_tercapai'] as bool?) ?? false,
        batasDp: m['batas_dp'] as String?,
        batasLunas: m['batas_lunas'] as String?,
      );
}
