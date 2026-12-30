// Daftar riwayat booking. Admin bisa menyetujui atau menolak, penyewa bisa membatalkan.

import 'package:flutter/material.dart';
import '../../database/db_helper.dart';
import '../../models/booking.dart';
import '../../services/session_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/gabung_patungan.dart';
import '../../widgets/hover_lift.dart';
import '../../widgets/lenis_scroll.dart';
import '../../widgets/motion.dart';
import '../../widgets/scroll_word_reveal.dart';
import '../../widgets/status_chip.dart';
import '../../utils/notif.dart';

class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  final _scroll = LenisScrollController();
  List<Booking> _data = [];
  int _idUser = 0;
  bool _admin = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    final sesi = await SessionService.baca();
    if (sesi == null) return;
    final admin = sesi.role == Role.admin;
    // Admin melihat semua transaksi, pengguna hanya miliknya sendiri
    final data = await DbHelper.instance.getBooking(idUser: admin ? null : sesi.id);
    if (!mounted) return;
    setState(() {
      _admin = admin;
      _idUser = sesi.id;
      _data = data;
      _loading = false;
    });
  }

  void _pesan(String? err, String ok) {
    if (!mounted) return;
    tampilHasil(context, err, ok);
  }

  Future<void> _setujui(Booking b) async {
    tampilNotif(context, 'Memproses persetujuan...', JenisNotif.proses);
    final err = await DbHelper.instance.konfirmasi(b.id!);
    _pesan(err, 'Booking dikonfirmasi');
    _muat();
  }

  Future<void> _tolak(Booking b) async {
    final c = TextEditingController();
    final alasan = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak booking'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Alasan penolakan'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
    c.dispose();
    if (alasan == null) return;
    if (alasan.isEmpty) {
      _pesan('Alasan wajib diisi', '');
      return;
    }
    final err = await DbHelper.instance.tolak(b.id!, alasan);
    _pesan(err, 'Booking ditolak, jam dibuka kembali');
    _muat();
  }

  Future<void> _batalkan(Booking b) async {
    final err = await DbHelper.instance.batalkan(b.id!, _idUser);
    _pesan(err, 'Booking dibatalkan');
    _muat();
  }

  Future<void> _gabung() async {
    final id = await tampilkanGabungPatungan(context);
    if (id == null || !mounted) return;
    await Navigator.pushNamed(context, '/patungan', arguments: id);
    _muat();
  }

  Future<void> _lihatPatungan(Booking b) async {
    await Navigator.pushNamed(context, '/patungan', arguments: b.id);
    _muat();
  }

  /// Progress milestone bersama untuk booking patungan.
  Widget _ringkasPatungan(Booking b) {
    final persen = (b.persenTerkumpul * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Icon(Icons.groups, size: 16, color: AppColors.aksen),
          const SizedBox(width: 6),
          Text('Patungan ${b.jumlahOrang} orang',
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.aksen)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: b.persenTerkumpul,
            minHeight: 8,
            backgroundColor: AppColors.a(AppColors.lantaiGelap, .8),
            color: AppColors.aksen,
          ),
        ),
        const SizedBox(height: 4),
        Text('Terkumpul ${rupiah(b.terkumpul)} ($persen%)',
            style: const TextStyle(color: AppColors.redup, fontSize: 12)),
      ],
    );
  }

  List<Widget> _tombolPatungan(Booking b) {
    final aktif = b.status == StatusBooking.menunggu;
    final bisaBatal = !_admin &&
        b.idUser == _idUser &&
        (aktif || b.status == StatusBooking.dikonfirmasi);
    return [
      const SizedBox(height: 10),
      Wrap(
        alignment: WrapAlignment.end,
        spacing: 8,
        runSpacing: 4,
        children: [
          if (_admin && aktif)
            OutlinedButton(
                onPressed: () => _tolak(b), child: const Text('Tolak')),
          if (bisaBatal)
            TextButton(
                onPressed: () => _batalkan(b), child: const Text('Batalkan')),
          FilledButton.icon(
            onPressed: () => _lihatPatungan(b),
            icon: const Icon(Icons.groups, size: 18),
            label: Text(_admin ? 'Kelola pembayaran' : 'Lihat patungan'),
          ),
        ],
      ),
    ];
  }

  Future<void> _bayar(Booking b) async {
    await Navigator.pushNamed(context, '/pembayaran', arguments: b.id);
    _muat();
  }

  List<Widget> _tombol(Booking b) {
    if (b.patungan) return _tombolPatungan(b);
    final aktif = b.status == StatusBooking.menunggu;
    final bisaBatal = b.status == StatusBooking.dikonfirmasi ||
        b.status == StatusBooking.menunggu;
    if (_admin) {
      // Admin hanya mengonfirmasi atau menolak.
      if (!aktif) return const [];
      final sudahBayar = b.statusBayar == StatusBayar.menungguVerifikasi;
      return [
        const SizedBox(height: 10),
        if (!sudahBayar && Operasional.wajibBayarSebelumKonfirmasi)
          const Text('Menunggu penyewa membayar',
              style: TextStyle(color: AppColors.redup)),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(onPressed: () => _tolak(b), child: const Text('Tolak')),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: (sudahBayar || !Operasional.wajibBayarSebelumKonfirmasi)
                  ? () => _setujui(b)
                  : null,
              child: const Text('Setujui'),
            ),
          ],
        ),
      ];
    }
    // Penyewa
    return [
      if (aktif && b.statusBayar == StatusBayar.belum)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => _bayar(b),
              icon: const Icon(Icons.qr_code_2),
              label: const Text('Bayar sekarang'),
            ),
          ),
        ),
      if (bisaBatal)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
              onPressed: () => _batalkan(b), child: const Text('Batalkan')),
        ),
    ];
  }

  Widget _kartu(Booking b, int i) {
    return HoverLift(
      onTap: b.patungan ? () => _lihatPatungan(b) : null,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(b.namaLapangan ?? '-',
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.teks)),
                ),
                StatusChip(b.status),
              ],
            ),
            const SizedBox(height: 6),
            Text(
                '${b.tanggal}, ${b.jamMulai} - ${b.jamSelesai}${b.selesaiMenit > 1440 ? ' (dini hari)' : ''}',
                style: const TextStyle(color: AppColors.teks)),
            if (_admin)
              Text('Penyewa: ${b.namaUser}',
                  style: const TextStyle(color: AppColors.redup)),
            const SizedBox(height: 6),
            Text(rupiah(b.totalHarga),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.aksen)),
            if (b.patungan)
              _ringkasPatungan(b)
            else
              Text('Pembayaran: ${StatusBayar.label(b.statusBayar)}',
                  style: const TextStyle(color: AppColors.redup, fontSize: 12)),
            Text('Diajukan ${b.tanggalBooking}',
                style: const TextStyle(color: AppColors.redup, fontSize: 12)),
            if (b.alasan.isNotEmpty)
              Text('Alasan: ${b.alasan}',
                  style: const TextStyle(color: AppColors.redup)),
            if (b.catatan.isNotEmpty)
              Text('Catatan: ${b.catatan}',
                  style: const TextStyle(color: AppColors.redup)),
            ..._tombol(b),
          ],
        ),
      ),
    ).masuk(i);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      floatingActionButton: _admin
          ? null
          : FloatingActionButton.extended(
              onPressed: _gabung,
              icon: const Icon(Icons.group_add),
              label: const Text('Gabung patungan'),
            ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _muat,
          child: CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                  child: ScrollWordReveal(
                    _admin ? 'Semua booking yang masuk' : 'Riwayat pembayaran kamu',
                    style: AppText.hero,
                  ),
                ),
              ),
              if (_data.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                      icon: Icons.history, pesan: 'Belum ada booking'),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _kartu(_data[i], i),
                    childCount: _data.length,
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          ),
        ),
      ),
    );
  }
}
