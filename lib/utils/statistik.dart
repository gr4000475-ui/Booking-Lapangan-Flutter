// Mengolah daftar booking menjadi data untuk grafik dashboard admin (per bulan, per lapangan, dan per status).

import '../models/booking.dart';
import '../utils/constants.dart';

class Titik {
  final String label;
  final num nilai;
  const Titik(this.label, this.nilai);
}

const _namaBulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// Booking yang sudah dibayar lunas dan dikonfirmasi (dihitung sebagai pendapatan).
bool sudahLunas(Booking b) =>
    (b.status == StatusBooking.dikonfirmasi || b.status == StatusBooking.selesai) &&
    b.statusBayar == StatusBayar.lunas;

String _namaLap(Booking b) {
  final n = b.namaLapangan;
  return (n == null || n.isEmpty) ? 'Lapangan' : n;
}

List<Titik> _urut(Map<String, num> m, int top) {
  final l = m.entries.map((e) => Titik(e.key, e.value)).toList()
    ..sort((a, b) => b.nilai.compareTo(a.nilai));
  return l.take(top).toList();
}

/// 1. Jumlah transaksi per lapangan: lapangan yang paling banyak disewa.
List<Titik> transaksiPerLapangan(List<Booking> data, {int top = 6}) {
  final m = <String, num>{};
  for (final b in data) {
    m[_namaLap(b)] = (m[_namaLap(b)] ?? 0) + 1;
  }
  return _urut(m, top);
}

/// 2. Total pendapatan per lapangan: lapangan dengan pendapatan terbesar.
List<Titik> pendapatanPerLapangan(List<Booking> data, {int top = 6}) {
  final m = <String, num>{};
  for (final b in data.where(sudahLunas)) {
    m[_namaLap(b)] = (m[_namaLap(b)] ?? 0) + b.totalHarga;
  }
  return _urut(m, top);
}

/// 3. Tren transaksi bulanan (jumlah booking) untuk beberapa bulan terakhir.
List<Titik> trenBulanan(List<Booking> data, {int bulan = 6}) {
  final now = DateTime.now();
  final daftar = List.generate(
      bulan, (i) => DateTime(now.year, now.month - (bulan - 1 - i), 1));
  String kunci(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';
  final m = {for (final d in daftar) kunci(d): 0};
  for (final b in data) {
    if (b.tanggalBooking.length < 7) continue;
    final k = b.tanggalBooking.substring(0, 7);
    if (m.containsKey(k)) m[k] = m[k]! + 1;
  }
  return [for (final d in daftar) Titik(_namaBulan[d.month - 1], m[kunci(d)]!)];
}

/// 3b. Tren transaksi mingguan (Senin-Minggu) untuk beberapa minggu terakhir.
List<Titik> trenMingguan(List<Booking> data, {int minggu = 8}) {
  final now = DateTime.now();
  final senin = DateTime(now.year, now.month, now.day - (now.weekday - 1));
  final mulai = List.generate(minggu,
      (i) => DateTime(senin.year, senin.month, senin.day - 7 * (minggu - 1 - i)));
  final hitung = List<int>.filled(minggu, 0);
  for (final b in data) {
    if (b.tanggalBooking.length < 10) continue;
    final d = DateTime.tryParse(b.tanggalBooking.substring(0, 10));
    if (d == null) continue;
    for (var i = 0; i < minggu; i++) {
      final awal = mulai[i];
      final akhir = DateTime(awal.year, awal.month, awal.day + 7);
      if (!d.isBefore(awal) && d.isBefore(akhir)) {
        hitung[i]++;
        break;
      }
    }
  }
  return [
    for (var i = 0; i < minggu; i++)
      Titik('${mulai[i].day}/${mulai[i].month}', hitung[i]),
  ];
}

/// 4. Jam mulai yang paling diminati: 8 jam tersering, diurutkan menurut jam.
List<Titik> jamTeramai(List<Booking> data, {int top = 8}) {
  final m = <int, int>{};
  for (final b in data) {
    final jam = (b.mulaiMenit ~/ 60) % 24;
    m[jam] = (m[jam] ?? 0) + 1;
  }
  final ambil = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  final terpilih = ambil.take(top).toList()..sort((a, b) => a.key.compareTo(b.key));
  return [
    for (final e in terpilih)
      Titik('${e.key.toString().padLeft(2, '0')}.00', e.value),
  ];
}

/// 5. Status transaksi: Berhasil, Pending, Dibatalkan.
/// Dibatalkan mencakup booking yang dibatalkan, ditolak, atau kedaluwarsa.
Map<String, int> statusTransaksi(List<Booking> data) {
  var berhasil = 0, pending = 0, batal = 0;
  for (final b in data) {
    if (b.status == StatusBooking.dikonfirmasi || b.status == StatusBooking.selesai) {
      berhasil++;
    } else if (b.status == StatusBooking.menunggu) {
      pending++;
    } else {
      batal++;
    }
  }
  return {'Berhasil': berhasil, 'Pending': pending, 'Dibatalkan': batal};
}
