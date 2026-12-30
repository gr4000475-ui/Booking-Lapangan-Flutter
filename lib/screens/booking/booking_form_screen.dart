// Form pengajuan booking: pilih tanggal, jam, durasi, dan opsi patungan.

import 'package:flutter/material.dart';
import '../../database/db_helper.dart';
import '../../models/lapangan.dart';
import '../../services/session_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../utils/notif.dart';

/// Penyewa memilih tanggal, jam mulai, dan durasi. Jam tersedia dihitung otomatis
/// dari jam operasional (08:00 - 01:00) dikurangi booking yang memblokir.
class BookingFormScreen extends StatefulWidget {
  const BookingFormScreen({super.key});

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  // Controller untuk membaca teks catatan yang diketik pengguna.
  final _catatan = TextEditingController();
  Lapangan? _l;
  late DateTime _tanggal;
  // Menyimpan daftar menit/jam yang sudah dipesan pada tanggal terpilih.
  Set<int> _terpakai = {};
  int? _mulai;
  int _durasi = 1;
  bool _patungan = false;
  int _orang = 2;
  bool _init = false;
  bool _loadingJam = true;
  bool _simpan = false;

  // Mengambil ID lapangan dari arguments route dan menyiapkan tanggal awal.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final n = DateTime.now();
    _tanggal = DateTime(n.year, n.month, n.day);
    final args = ModalRoute.of(context)!.settings.arguments as Map;
    _muatLapangan(args['idLapangan'] as int);
  }

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  // Mengambil detail lapangan berdasarkan ID yang dikirim dari halaman sebelumnya.
  Future<void> _muatLapangan(int id) async {
    final l = await DbHelper.instance.getLapanganById(id);
    if (!mounted) return;
    setState(() => _l = l);
    await _muatJam();
  }

  // Meminta database daftar jam yang sudah terpakai untuk lapangan dan tanggal ini.
  Future<void> _muatJam() async {
    if (_l == null) return;
    setState(() => _loadingJam = true);
    // Hasil query database disimpan ke variabel t.
    final t = await DbHelper.instance.jamTerpakai(_l!.id!, fmtTanggal(_tanggal));
    if (!mounted) return;
    setState(() {
      _terpakai = t;
      _loadingJam = false;
      if (_mulai != null && !_bisaDipilih(_mulai!)) _mulai = null;
      if (_mulai != null && _durasi > _maksDurasi(_mulai!)) {
        _durasi = _maksDurasi(_mulai!);
      }
    });
  }

  /// Patungan butuh jadwal minimal 6 jam dari sekarang (waktu untuk DP dan pelunasan).
  bool _bisaPatungan() {
    if (_mulai == null) return false;
    return waktuDari(fmtTanggal(_tanggal), _mulai!)
            .difference(DateTime.now()) >=
        const Duration(hours: 6);
  }

  List<Widget> _blokPatungan(int total) {
    final bisa = _bisaPatungan();
    final pakai = _patungan && bisa;
    final dasar = total ~/ _orang;
    final bagianKamu = total - dasar * (_orang - 1);
    return [
      const SizedBox(height: 8),
      Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Patungan dengan teman',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                    bisa
                        ? 'Biaya dibagi per orang dan dibayar bertahap'
                        : 'Patungan butuh jadwal minimal 6 jam dari sekarang',
                    style: AppText.redup),
                value: pakai,
                onChanged: bisa ? (v) => setState(() => _patungan = v) : null,
              ),
              if (pakai) ...[
                Row(children: [
                  const Expanded(child: Text('Jumlah orang')),
                  IconButton(
                    onPressed: _orang > 2 ? () => setState(() => _orang--) : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('$_orang',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800)),
                  IconButton(
                    onPressed:
                        _orang < 10 ? () => setState(() => _orang++) : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ]),
                Text(
                    'Per orang ${rupiah(dasar)}${bagianKamu != dasar ? ' (bagianmu ${rupiah(bagianKamu)}, termasuk sisa pembulatan)' : ''}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.aksen)),
                const SizedBox(height: 6),
                const Text(
                    'Tiap orang membayar DP 50% lalu pelunasan. Milestone booking: 50% terkumpul mengamankan jam, 100% terkumpul otomatis dikonfirmasi.',
                    style: AppText.redup),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    ];
  }

  bool _sudahLewat(int menit) =>
      !waktuDari(fmtTanggal(_tanggal), menit).isAfter(DateTime.now());

  // Jam hanya bisa dipilih jika belum dipesan dan waktunya belum lewat.
  bool _bisaDipilih(int menit) =>
      !_terpakai.contains(menit) && !_sudahLewat(menit);

  /// Berapa jam berurutan yang masih kosong mulai dari [mulai].
  // Menghitung berapa jam berturut-turut yang masih tersedia dari jam mulai.
  int _maksDurasi(int mulai) {
    var n = 0;
    for (var m = mulai;
        m < Operasional.tutup && n < Operasional.maksDurasiJam;
        m += 60) {
      if (!_bisaDipilih(m)) break;
      n++;
    }
    return n;
  }

  // Membuka kalender; setelah tanggal berubah, pilihan jam dan durasi di-reset.
  Future<void> _pilihTanggal() async {
    final sekarang = DateTime.now();
    final awal = DateTime(sekarang.year, sekarang.month, sekarang.day);
    final t = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: awal,
      lastDate: awal.add(const Duration(days: Operasional.maksHariKeDepan)),
    );
    if (t == null) return;
    setState(() {
      _tanggal = t;
      _mulai = null;
      _durasi = 1;
    });
    await _muatJam();
  }

  // Fungsi utama saat tombol Booking ditekan: validasi sesi lalu kirim data booking.
  Future<void> _ajukan() async {
    final sesi = await SessionService.baca();
    if (sesi == null || _l == null || _mulai == null) return;
    final pakai = _patungan && _bisaPatungan();
    setState(() => _simpan = true);
    tampilNotif(context, 'Memproses booking...', JenisNotif.proses);
    // Mengirim data booking ke DbHelper untuk diproses/disimpan ke database.
    final hasil = await DbHelper.instance.buatBooking(
      idUser: sesi.id,
      idLapangan: _l!.id!,
      tanggal: fmtTanggal(_tanggal),
      mulaiMenit: _mulai!,
      durasiJam: _durasi,
      catatan: _catatan.text.trim(),
      jumlahOrang: pakai ? _orang : 1,
    );
    if (!mounted) return;
    if (hasil.error != null) {
      setState(() => _simpan = false);
      tampilNotif(context, hasil.error!, JenisNotif.gagal);
      await _muatJam();
      return;
    }
    // Patungan: ke halaman patungan (kode ajakan + tagihan per orang).
    // Booking biasa: ke pembayaran; jam sudah ditahan selama batas waktu bayar.
    tampilNotif(context,
        pakai ? 'Patungan dibuat. Bagikan kode ke teman.' : 'Booking berhasil dibuat. Silakan lakukan pembayaran.',
        JenisNotif.sukses);
    Navigator.pushReplacementNamed(context, pakai ? '/patungan' : '/pembayaran',
        arguments: hasil.id);
  }

  // build menyusun seluruh tampilan form booking yang dilihat pengguna.
  @override
  Widget build(BuildContext context) {
    if (_l == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Form Booking')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final l = _l!;
    final jam = <int>[
      for (var m = Operasional.buka; m < Operasional.tutup; m += 60) m
    ];
    final maks = _mulai == null ? 0 : _maksDurasi(_mulai!);
    final selesai = _mulai == null ? null : _mulai! + _durasi * 60;
    final total = l.hargaPerJam * _durasi;

    return Scaffold(
      appBar: AppBar(title: const Text('Form Booking')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l.nama,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          Text('${l.namaJenis ?? ''} • ${rupiah(l.hargaPerJam)} / jam',
              style: AppText.redup),
          Text(
              'Buka ${fmtMenit(Operasional.buka)} - ${fmtMenit(Operasional.tutup)} (dini hari)',
              style: AppText.redup),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _pilihTanggal,
            icon: const Icon(Icons.calendar_today),
            label: Text('Tanggal: ${fmtTanggal(_tanggal)}'),
          ),
          const SizedBox(height: 16),
          const Text('Jam mulai',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('Jam yang abu-abu sudah dipesan atau sudah lewat.',
              style: AppText.redup),
          const SizedBox(height: 8),
          if (_loadingJam)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            // Wrap menyusun pilihan jam; tiap ChoiceChip mewakili satu slot waktu.
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in jam)
                  ChoiceChip(
                    // Teks jam yang ditampilkan, misalnya 08:00 atau 09:00.
                    label: Text(fmtMenit(m)),
                    // Chip terlihat terpilih jika nilainya sama dengan _mulai.
                    selected: _mulai == m,
                    // Jika jam valid, simpan pilihan jam dan sesuaikan durasi.
                    onSelected: _bisaDipilih(m)
                        ? (_) => setState(() {
                              _mulai = m;
                              if (_durasi > _maksDurasi(m)) {
                                _durasi = _maksDurasi(m);
                              }
                              if (_durasi < 1) _durasi = 1;
                            })
                        : null,
                  ),
              ],
            ),
          if (_mulai != null) ...[
            const SizedBox(height: 20),
            const Text('Durasi',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                // Membuat pilihan durasi sewa dari 1 jam sampai batas maksimal.
                for (var d = 1; d <= Operasional.maksDurasiJam; d++)
                  ChoiceChip(
                    label: Text('$d jam'),
                    selected: _durasi == d,
                    onSelected:
                        d <= maks ? (_) => setState(() => _durasi = d) : null,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tanggal : ${fmtTanggal(_tanggal)}'),
                    Text(
                        'Jam     : ${fmtMenit(_mulai!)} - ${fmtMenit(selesai!)}${selesai > 1440 ? ' (dini hari)' : ''}'),
                    Text('Durasi  : $_durasi jam'),
                    const SizedBox(height: 8),
                    Text('Total   : ${rupiah(total)}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ],
          if (_mulai != null) ..._blokPatungan(total),
          const SizedBox(height: 12),
          // Kolom catatan opsional dari pengguna.
          TextField(
            controller: _catatan,
            maxLines: 2,
            decoration: const InputDecoration(
                labelText: 'Catatan (opsional)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 8),
          Text(
              (_patungan && _bisaPatungan())
                  ? 'Jam ditahan sampai DP 50% terkumpul (maksimal 24 jam), lalu sampai 2 jam sebelum main untuk pelunasan. Jika target tidak tercapai, booking otomatis kedaluwarsa.'
                  : 'Jam ditahan ${Operasional.tahanMenit} menit untuk pembayaran. Jika tidak dibayar, booking otomatis kedaluwarsa.',
              style: AppText.redup),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            // Tombol dinonaktifkan jika jam belum dipilih atau proses sedang berjalan.
            child: FilledButton(
              onPressed: (_mulai == null || _simpan) ? null : _ajukan,
              child: Text((_patungan && _bisaPatungan()) ? 'Buat patungan' : 'Booking & Bayar'),
            ),
          ),
        ],
      ),
    );
  }
}
