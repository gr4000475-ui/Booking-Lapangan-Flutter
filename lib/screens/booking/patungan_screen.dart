// Halaman patungan: progres pembayaran bersama dan tagihan DP serta pelunasan tiap anggota.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../database/db_helper.dart';
import '../../models/booking.dart';
import '../../models/patungan.dart';
import '../../services/session_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../utils/qris.dart';
import '../../utils/whatsapp.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/qris_card.dart';
import '../../widgets/status_chip.dart';
import '../../utils/notif.dart';

class _ChipBayar extends StatelessWidget {
  final String status;
  const _ChipBayar(this.status);

  @override
  Widget build(BuildContext context) {
    final (Color warna, String teks) = switch (status) {
      'lunas' => (Colors.greenAccent, 'Lunas'),
      'menunggu_verifikasi' => (Colors.white, 'Diverifikasi'),
      _ => (Colors.grey, 'Belum bayar'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: warna.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: warna),
      ),
      child: Text(teks,
          style: TextStyle(
              color: warna, fontWeight: FontWeight.w600, fontSize: 11)),
    );
  }
}

/// Progress bar dengan penanda milestone 50% dan 100%.
class _BarMilestone extends StatelessWidget {
  final double persen;
  const _BarMilestone(this.persen);

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        return SizedBox(
          height: 22,
          child: Stack(children: [
            Positioned(
              top: 6,
              left: 0,
              right: 0,
              child: Container(
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.a(AppColors.lantaiGelap, .8),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.garis),
                ),
              ),
            ),
            Positioned(
              top: 6,
              left: 0,
              child: Container(
                height: 10,
                width: w * persen,
                decoration: BoxDecoration(
                  color: AppColors.aksen,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: w * .5 - 1,
              child: Container(width: 2, height: 22, color: AppColors.teks),
            ),
          ]),
        );
      }),
      const SizedBox(
        height: 16,
        child: Stack(children: [
          Align(
              alignment: Alignment.centerLeft,
              child: Text('0%', style: AppText.redup)),
          Align(
              alignment: Alignment.center,
              child: Text('50%', style: AppText.redup)),
          Align(
              alignment: Alignment.centerRight,
              child: Text('100%', style: AppText.redup)),
        ]),
      ),
    ]);
  }
}

/// Halaman patungan: kode ajakan, milestone bersama, tagihan pribadi (DP + pelunasan),
/// dan daftar anggota. Admin memverifikasi tiap pembayaran dari halaman ini.
class PatunganScreen extends StatefulWidget {
  const PatunganScreen({super.key});

  @override
  State<PatunganScreen> createState() => _PatunganScreenState();
}

class _PatunganScreenState extends State<PatunganScreen> {
  int? _id;
  Booking? _b;
  List<AnggotaPatungan> _anggota = [];
  Sesi? _sesi;
  String _qris = '';
  Timer? _timer;
  bool _loading = true;
  bool _proses = false;
  bool _reloadHabis = false;

  bool get _admin => _sesi?.role == Role.admin;

  AnggotaPatungan? get _saya {
    final id = _sesi?.id;
    for (final a in _anggota) {
      if (a.idUser == id) return a;
    }
    return null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id != null) return;
    _id = ModalRoute.of(context)!.settings.arguments as int;
    _muat();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final b = _b;
      if (b != null &&
          b.status == StatusBooking.menunggu &&
          _sisa(b) <= Duration.zero &&
          !_reloadHabis) {
        _reloadHabis = true; // muat ulang sekali saat tenggat habis
        _muat();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _muat() async {
    final sesi = await SessionService.baca();
    final b = await DbHelper.instance.getBookingById(_id!);
    final a = await DbHelper.instance.getAnggotaPatungan(_id!);
    final q = await DbHelper.instance.getPengaturan('qris_payload');
    if (!mounted) return;
    setState(() {
      _sesi = sesi;
      _b = b;
      _anggota = a;
      _qris = q;
      _loading = false;
    });
  }

  Duration _sisa(Booking b) =>
      DateTime.parse(b.batasKonfirmasi).difference(DateTime.now());

  String _fmtSisa(Duration d) {
    if (d <= Duration.zero) return '00:00:00';
    String dua(int n) => n.toString().padLeft(2, '0');
    return '${dua(d.inHours)}:${dua(d.inMinutes % 60)}:${dua(d.inSeconds % 60)}';
  }

  void _info(String t, [JenisNotif jenis = JenisNotif.sukses]) => tampilNotif(context, t, jenis);

  Future<void> _aksi(Future<String?> Function() f, String sukses) async {
    if (!mounted) return;
    setState(() => _proses = true);
    tampilNotif(context, 'Memproses...', JenisNotif.proses);
    final err = await f();
    if (!mounted) return;
    setState(() => _proses = false);
    tampilHasil(context, err, sukses);
    await _muat();
  }

  Future<bool> _konfirmasi(String judul, String isi, String tombol) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(judul),
        content: Text(isi),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Kembali')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true), child: Text(tombol)),
        ],
      ),
    );
    return ya == true;
  }

  Future<void> _bayar(BayarTahap t) async {
    final payload = Qris.pakaiAtauDemo(_qris);
    final lanjut = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.kartu,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Bayar ${TahapBayar.label(t.tahap)}', style: AppText.bagian),
              const SizedBox(height: 14),
              QrisCard(payload: payload, nominal: t.jumlah, ukuranQr: 200),
              const SizedBox(height: 12),
              const Text(
                  'Scan dengan e-wallet atau mobile banking. Nominal terisi otomatis.',
                  textAlign: TextAlign.center,
                  style: AppText.redup),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Saya sudah bayar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (lanjut != true || !mounted) return;
    await _aksi(() => DbHelper.instance.tandaiBayarTahap(t.id),
        'Pembayaran ditandai. Menunggu verifikasi admin.');
  }

  Widget _kotak(List<Widget> anak, {Color? garis}) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.kartu,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: garis ?? AppColors.garis, width: 1.5),
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: anak),
      );

  Widget _judul(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t,
            style: const TextStyle(
                fontWeight: FontWeight.w800, color: AppColors.teks)),
      );

  Widget _milestone(bool selesai, String judul, String ket) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(selesai ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 20,
                color: selesai ? Colors.greenAccent : AppColors.redup),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(judul,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.teks)),
                  Text(ket, style: AppText.redup),
                ],
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final b = _b;
    return Scaffold(
      appBar: AppBar(title: const Text('Patungan')),
      body: b == null
          ? (_loading
              ? const Center(child: CircularProgressIndicator())
              : const EmptyState(
                  icon: Icons.search_off, pesan: 'Booking tidak ditemukan'))
          : RefreshIndicator(onRefresh: _muat, child: _isi(b)),
    );
  }

  Widget _isi(Booking b) {
    final aktif = b.status == StatusBooking.menunggu;
    final saya = _saya;
    final pembuat = _sesi != null && b.idUser == _sesi!.id;
    final menungguRp =
        _anggota.fold<int>(0, (jml, a) => jml + a.menungguVerifikasi);
    final persen = (b.persenTerkumpul * 100).round();
    final tutup = b.status == StatusBooking.kedaluwarsa ||
        b.status == StatusBooking.ditolak ||
        b.status == StatusBooking.dibatalkan;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        _kotak([
          Row(children: [
            Expanded(child: Text(b.namaLapangan ?? '-', style: AppText.bagian)),
            StatusChip(b.status),
          ]),
          const SizedBox(height: 6),
          Text(
              '${b.tanggal}, ${b.jamMulai} - ${b.jamSelesai}${b.selesaiMenit > 1440 ? ' (dini hari)' : ''}',
              style: const TextStyle(color: AppColors.teks)),
          const SizedBox(height: 8),
          Text(rupiah(b.totalHarga),
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.aksen)),
          Text('Dibagi ${b.jumlahOrang} orang', style: AppText.redup),
          if (b.alasan.isNotEmpty)
            Text('Alasan: ${b.alasan}', style: AppText.redup),
        ]),

        if (b.status == StatusBooking.dikonfirmasi)
          _kotak([
            const Row(children: [
              Icon(Icons.check_circle_outline, color: AppColors.aksen),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                    'Semua bagian sudah lunas. Booking dikonfirmasi, sampai jumpa di lapangan!',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.teks)),
              ),
            ]),
          ], garis: AppColors.aksen),

        if (aktif && b.kodePatungan != null)
          _kotak([
            _judul('Kode patungan'),
            Row(children: [
              Expanded(
                child: SelectableText(b.kodePatungan!,
                    style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 5,
                        color: AppColors.aksen)),
              ),
              IconButton(
                tooltip: 'Salin kode',
                icon: const Icon(Icons.copy, size: 20),
                color: AppColors.redup,
                onPressed: () async {
                  await Clipboard.setData(
                      ClipboardData(text: b.kodePatungan!));
                  if (mounted) _info('Kode disalin');
                },
              ),
            ]),
            Text(
                'Terisi ${_anggota.length} dari ${b.jumlahOrang} orang. Teman memasukkan kode ini lewat tombol "Gabung patungan" di tab Riwayat.',
                style: AppText.redup),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final ok = await bagikanWhatsApp(
                    'Yuk patungan main di ${b.namaLapangan ?? 'lapangan'} '
                    '(${b.tanggal}, ${b.jamMulai} - ${b.jamSelesai}). '
                    'Bagianmu ${rupiah(b.totalHarga ~/ b.jumlahOrang)}. '
                    'Buka aplikasi Booking Lapangan > Riwayat > Gabung patungan, '
                    'lalu masukkan kode ${b.kodePatungan}.');
                if (!ok && mounted) _info('WhatsApp tidak bisa dibuka', JenisNotif.gagal);
              },
              icon: const Icon(Icons.share, size: 18),
              label: const Text('Bagikan lewat WhatsApp'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 46),
                foregroundColor: AppColors.teks,
                side: const BorderSide(color: AppColors.garis, width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ]),

        _kotak([
          _judul('Milestone pembayaran bersama'),
          _BarMilestone(b.persenTerkumpul),
          const SizedBox(height: 8),
          Text('Terkumpul ${rupiah(b.terkumpul)} dari ${rupiah(b.totalHarga)} ($persen%)',
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.teks)),
          if (menungguRp > 0)
            Text('Menunggu verifikasi admin: ${rupiah(menungguRp)}',
                style: AppText.redup),
          _milestone(b.dpTercapai, '50% terkumpul',
              'Jam diamankan dan tenggat diperpanjang sampai batas pelunasan.'),
          _milestone(
              b.status == StatusBooking.dikonfirmasi ||
                  b.status == StatusBooking.selesai,
              '100% terkumpul',
              'Booking otomatis dikonfirmasi.'),
          if (aktif) ...[
            const SizedBox(height: 12),
            Text(
                '${b.dpTercapai ? 'Batas pelunasan' : 'Batas DP'}: ${b.batasKonfirmasi.substring(0, 16)}',
                style: const TextStyle(color: AppColors.teks)),
            Text('Sisa waktu ${_fmtSisa(_sisa(b))}',
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.aksen)),
          ],
        ]),

        if (saya != null)
          _kotak([
            _judul('Bagian kamu • ${rupiah(saya.tagihan)}'),
            for (final t in [saya.dp, saya.pelunasan].whereType<BayarTahap>())
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(TahapBayar.label(t.tahap),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.teks)),
                        Text(rupiah(t.jumlah), style: AppText.redup),
                      ],
                    ),
                  ),
                  _ChipBayar(t.status),
                  const SizedBox(width: 8),
                  if (aktif &&
                      t.belum &&
                      (t.tahap == TahapBayar.dp || !(saya.dp?.belum ?? true)))
                    FilledButton(
                      onPressed: _proses ? null : () => _bayar(t),
                      style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 16)),
                      child: const Text('Bayar'),
                    )
                  else if (aktif && t.belum && t.tahap == TahapBayar.pelunasan)
                    const Text('Bayar DP dulu', style: AppText.redup),
                ]),
              ),
          ]),

        _kotak([
          _judul('Anggota (${_anggota.length}/${b.jumlahOrang})'),
          for (final a in _anggota)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.person_outline,
                        size: 18, color: AppColors.redup),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                          '${a.nama}${a.idUser == b.idUser ? ' (pembuat)' : ''}${a.idUser == _sesi?.id ? ' • kamu' : ''}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.teks)),
                    ),
                    Text(rupiah(a.tagihan), style: AppText.redup),
                  ]),
                  for (final t in a.bayar)
                    Padding(
                      padding: const EdgeInsets.only(left: 26, top: 6),
                      child: Row(children: [
                        Expanded(
                            child: Text(
                                '${TahapBayar.label(t.tahap)} • ${rupiah(t.jumlah)}',
                                style: AppText.redup)),
                        _ChipBayar(t.status),
                        if (_admin && aktif && t.menunggu) ...[
                          const SizedBox(width: 6),
                          TextButton(
                            onPressed: _proses
                                ? null
                                : () => _aksi(
                                    () => DbHelper.instance.tolakBayar(t.id),
                                    'Pembayaran ditolak'),
                            style: TextButton.styleFrom(
                                foregroundColor: AppColors.galat,
                                minimumSize: const Size(0, 36),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8)),
                            child: const Text('Tolak'),
                          ),
                          FilledButton(
                            onPressed: _proses
                                ? null
                                : () => _aksi(
                                    () => DbHelper.instance
                                        .verifikasiBayar(t.id),
                                    'Pembayaran diverifikasi'),
                            style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 36),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12)),
                            child: const Text('Verifikasi'),
                          ),
                        ],
                      ]),
                    ),
                ],
              ),
            ),
          if (aktif)
            for (var i = _anggota.length; i < b.jumlahOrang; i++)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Icon(Icons.person_add_alt,
                      size: 18, color: AppColors.redup),
                  SizedBox(width: 8),
                  Text('Slot kosong', style: AppText.redup),
                ]),
              ),
        ]),

        if (tutup && b.terkumpul > 0)
          _kotak([
            Text(
                '${rupiah(b.terkumpul)} sudah terverifikasi sebelum booking ini ditutup. Pengembalian dana dilakukan manual, hubungi admin.',
                style: const TextStyle(color: AppColors.galat)),
          ]),

        if (aktif && saya != null && !pembuat)
          TextButton(
            onPressed: _proses
                ? null
                : () async {
                    if (await _konfirmasi('Keluar dari patungan?',
                        'Slotmu akan dibuka untuk orang lain.', 'Keluar')) {
                      if (!mounted) return;
                      setState(() => _proses = true);
                      final err = await DbHelper.instance
                          .keluarPatungan(b.id!);
                      if (!mounted) return;
                      setState(() => _proses = false);
                      if (err != null) {
                        _info(err, JenisNotif.gagal);
                      } else {
                        _info('Kamu keluar dari patungan');
                        Navigator.pop(context);
                      }
                    }
                  },
            style: TextButton.styleFrom(foregroundColor: AppColors.galat),
            child: const Text('Keluar dari patungan'),
          ),

        if (pembuat &&
            !_admin &&
            (aktif || b.status == StatusBooking.dikonfirmasi))
          TextButton(
            onPressed: _proses
                ? null
                : () async {
                    if (await _konfirmasi('Batalkan booking?',
                        'Jam dilepas dan patungan ditutup untuk semua anggota.',
                        'Batalkan booking')) {
                      _aksi(
                          () => DbHelper.instance.batalkan(b.id!, _sesi!.id),
                          'Booking dibatalkan');
                    }
                  },
            style: TextButton.styleFrom(foregroundColor: AppColors.galat),
            child: const Text('Batalkan booking'),
          ),
      ],
    );
  }
}
