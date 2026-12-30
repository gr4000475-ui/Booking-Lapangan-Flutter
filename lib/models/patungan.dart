// Model patungan: pembagian biaya satu booking ke beberapa anggota, dengan tagihan DP (50%) dan pelunasan.

/// Tahap pembayaran per orang (milestone pribadi): DP 50% lalu pelunasan.
class TahapBayar {
  static const dp = 'dp';
  static const pelunasan = 'pelunasan';

  static String label(String t) => t == dp ? 'DP (50%)' : 'Pelunasan';
}

class BayarTahap {
  final int id;
  final int idAnggota;
  final String tahap;
  final int jumlah;
  final String status; // belum_bayar | menunggu_verifikasi | lunas

  BayarTahap({
    required this.id,
    required this.idAnggota,
    required this.tahap,
    required this.jumlah,
    required this.status,
  });

  // Status tiap tagihan: lunas, menunggu verifikasi admin, atau belum bayar.
  bool get lunas => status == 'lunas';
  bool get menunggu => status == 'menunggu_verifikasi';
  bool get belum => status == 'belum_bayar';

  factory BayarTahap.fromMap(Map<String, Object?> m) => BayarTahap(
        id: (m['id'] as num).toInt(),
        idAnggota: (m['id_anggota'] as num).toInt(),
        tahap: m['tahap'] as String,
        jumlah: (m['jumlah'] as num).toInt(),
        status: m['status'] as String,
      );
}

// Satu anggota patungan beserta tagihan pribadinya: DP dulu, lalu pelunasan.
class AnggotaPatungan {
  final int id;
  final int idBooking;
  final int idUser;
  final String nama;
  final int tagihan;
  final List<BayarTahap> bayar; // urut: DP, lalu pelunasan

  AnggotaPatungan({
    required this.id,
    required this.idBooking,
    required this.idUser,
    required this.nama,
    required this.tagihan,
    required this.bayar,
  });

  // Mengambil tagihan DP milik anggota ini. Null jika belum ada.
  BayarTahap? get dp {
    for (final b in bayar) {
      if (b.tahap == TahapBayar.dp) return b;
    }
    return null;
  }

  BayarTahap? get pelunasan {
    for (final b in bayar) {
      if (b.tahap == TahapBayar.pelunasan) return b;
    }
    return null;
  }

  // Total yang sudah lunas dari semua tagihan anggota ini.
  int get terbayar =>
      bayar.where((b) => b.lunas).fold(0, (jml, b) => jml + b.jumlah);
  int get menungguVerifikasi =>
      bayar.where((b) => b.menunggu).fold(0, (jml, b) => jml + b.jumlah);

  // Membaca anggota beserta daftar tagihannya dari hasil JOIN.
  factory AnggotaPatungan.fromMap(Map<String, Object?> m) {
    final mentah = m['patungan_bayar'];
    final bayar = <BayarTahap>[
      if (mentah is List)
        for (final e in mentah)
          BayarTahap.fromMap(Map<String, Object?>.from(e as Map)),
    ]..sort((a, b) => a.tahap == TahapBayar.dp ? -1 : (b.tahap == TahapBayar.dp ? 1 : 0));
    return AnggotaPatungan(
      id: (m['id'] as num).toInt(),
      idBooking: (m['id_booking'] as num).toInt(),
      idUser: (m['id_user'] as num).toInt(),
      nama: m['nama'] as String,
      tagihan: (m['tagihan'] as num).toInt(),
      bayar: bayar,
    );
  }
}

/// Ringkasan booking patungan dari kode (sebelum bergabung).
// Ringkasan patungan yang ditampilkan sebelum seseorang memutuskan bergabung lewat kode.
class InfoPatungan {
  final int idBooking;
  final String lapangan;
  final String pembuat;
  final String tanggal;
  final int mulaiMenit;
  final int selesaiMenit;
  final int total;
  final int jumlahOrang;
  final int terisi;
  final int tagihan; // bagian per orang
  final String status;
  final bool sudahGabung;

  InfoPatungan({
    required this.idBooking,
    required this.lapangan,
    required this.pembuat,
    required this.tanggal,
    required this.mulaiMenit,
    required this.selesaiMenit,
    required this.total,
    required this.jumlahOrang,
    required this.terisi,
    required this.tagihan,
    required this.status,
    required this.sudahGabung,
  });

  bool get penuh => terisi >= jumlahOrang;

  factory InfoPatungan.fromMap(Map<String, Object?> m) => InfoPatungan(
        idBooking: (m['id_booking'] as num).toInt(),
        lapangan: m['lapangan'] as String,
        pembuat: m['pembuat'] as String,
        tanggal: m['tanggal'] as String,
        mulaiMenit: (m['mulai_menit'] as num).toInt(),
        selesaiMenit: (m['selesai_menit'] as num).toInt(),
        total: (m['total'] as num).toInt(),
        jumlahOrang: (m['jumlah_orang'] as num).toInt(),
        terisi: (m['terisi'] as num).toInt(),
        tagihan: (m['tagihan'] as num).toInt(),
        status: m['status'] as String,
        sudahGabung: (m['sudah_gabung'] as bool?) ?? false,
      );
}
