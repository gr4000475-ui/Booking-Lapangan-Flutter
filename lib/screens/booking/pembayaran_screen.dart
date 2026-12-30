// Halaman pembayaran QRIS untuk booking, tombol 'Saya sudah bayar', dan batas waktu.

import 'dart:async';
import 'package:flutter/material.dart';
import '../../database/db_helper.dart';
import '../../models/booking.dart';
import '../../services/session_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../utils/qris.dart';
import '../../widgets/qris_card.dart';
import '../../widgets/status_chip.dart';
import '../../utils/notif.dart';

/// Menampilkan QRIS dinamis (nominal sudah terisi) untuk satu booking.
class PembayaranScreen extends StatefulWidget {
  const PembayaranScreen({super.key});

  @override
  State<PembayaranScreen> createState() => _PembayaranScreenState();
}

class _PembayaranScreenState extends State<PembayaranScreen> {
  Booking? _b;
  String _qris = '';
  int? _idBooking;
  int? _idUser;
  Timer? _timer;
  bool _proses = false;
  bool _reloadKarenaHabis = false;

  // Mengambil ID booking dari route dan menjalankan timer hitung mundur.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_idBooking != null) return;
    _idBooking = ModalRoute.of(context)!.settings.arguments as int;
    _muat();
    // Timer memperbarui tampilan setiap detik dan memuat ulang saat batas bayar habis.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final b = _b;
      if (b != null &&
          b.status == StatusBooking.menunggu &&
          _sisa(b) <= Duration.zero &&
          !_reloadKarenaHabis) {
        _reloadKarenaHabis = true;
        _muat();
      }
      setState(() {});
    });
  }

  @override
  // Hentikan timer saat halaman ditutup agar tidak berjalan di belakang layar.
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Memuat sesi pengguna, detail booking, dan konfigurasi QRIS dari database.
  Future<void> _muat() async {
    final sesi = await SessionService.baca();
    final b = await DbHelper.instance.getBookingById(_idBooking!);
    final q = await DbHelper.instance.getPengaturan('qris_payload');
    if (!mounted) return;
    setState(() {
      _idUser = sesi?.id;
      _b = b;
      _qris = q;
    });
  }

  // Menghitung sisa waktu dari batas konfirmasi sampai waktu sekarang.
  Duration _sisa(Booking b) =>
      DateTime.parse(b.batasKonfirmasi).difference(DateTime.now());

  String _fmtSisa(Duration d) {
    if (d <= Duration.zero) return '00:00';
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _pesan(String t, [JenisNotif jenis = JenisNotif.sukses]) => tampilNotif(context, t, jenis);

  // Dipanggil saat pengguna menekan tombol Saya sudah bayar.
  // Ini mengirim klaim pembayaran untuk diverifikasi admin, bukan verifikasi bank otomatis.
  Future<void> _sudahBayar() async {
    setState(() => _proses = true);
    tampilNotif(context, 'Mengirim konfirmasi pembayaran...', JenisNotif.proses);
    final err = await DbHelper.instance.tandaiSudahBayar(_b!.id!, _idUser!);
    if (!mounted) return;
    setState(() => _proses = false);
    tampilHasil(context, err, 'Pembayaran ditandai. Menunggu verifikasi admin.');
    await _muat();
  }

  // Meminta persetujuan pengguna sebelum membatalkan booking.
  Future<void> _batalkan() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Batalkan booking?'),
        content: const Text('Jam akan dilepas dan bisa dipesan orang lain.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Tidak')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Ya, batalkan')),
        ],
      ),
    );
    if (ya != true) return;
    final err = await DbHelper.instance.batalkan(_b!.id!, _idUser!);
    if (!mounted) return;
    if (err != null) _pesan(err, JenisNotif.gagal);
    await _muat();
  }

  // Menampilkan ringkasan booking, status, QRIS, dan tombol sesuai status pembayaran.
  @override
  Widget build(BuildContext context) {
    final b = _b;
    if (b == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pembayaran')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    // Mengambil payload QRIS yang tersimpan; gunakan data demo jika belum tersedia.
    final payload = Qris.pakaiAtauDemo(_qris);
    final bisaBayar =
        b.status == StatusBooking.menunggu && b.statusBayar == StatusBayar.belum;

    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text(b.namaLapangan ?? '-',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                    ),
                    StatusChip(b.status),
                  ]),
                  const SizedBox(height: 6),
                  Text('${b.tanggal}, ${b.jamMulai} - ${b.jamSelesai}${b.selesaiMenit > 1440 ? ' (dini hari)' : ''}'),
                  Text('Durasi ${b.durasiJam} jam'),
                  const SizedBox(height: 8),
                  Text(rupiah(b.totalHarga),
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.aksen)),
                  Text('Pembayaran: ${StatusBayar.label(b.statusBayar)}',
                      style: AppText.redup),
                  if (b.alasan.isNotEmpty)
                    Text('Alasan: ${b.alasan}', style: AppText.redup),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (bisaBayar) ...[
            Center(
              child: Text('Bayar sebelum ${_fmtSisa(_sisa(b))}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 12),
            // Widget QrisCard menampilkan QR pembayaran sesuai nominal booking.
            Center(child: QrisCard(payload: payload, nominal: b.totalHarga)),
            const SizedBox(height: 12),
            const Text(
                'Scan dengan aplikasi e-wallet atau mobile banking. Nominal terisi otomatis.',
                textAlign: TextAlign.center,
                style: AppText.redup),
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: FilledButton(
                // Cegah tombol ditekan berulang saat konfirmasi sedang diproses.
                onPressed: _proses ? null : _sudahBayar,
                child: const Text('Saya sudah bayar'),
              ),
            ),
            TextButton(onPressed: _batalkan, child: const Text('Batalkan booking')),
          ] else if (b.status == StatusBooking.menunggu) ...[
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                    'Pembayaran Anda sedang diverifikasi pengelola. Jam tetap ditahan sampai ada keputusan.'),
              ),
            ),
            TextButton(onPressed: _batalkan, child: const Text('Batalkan booking')),
          ] else if (b.status == StatusBooking.dikonfirmasi) ...[
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Booking dikonfirmasi. Sampai jumpa di lapangan!'),
              ),
            ),
            TextButton(onPressed: _batalkan, child: const Text('Batalkan booking')),
          ],
        ],
      ),
    );
  }
}
