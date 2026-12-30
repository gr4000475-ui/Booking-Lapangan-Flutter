// Detail satu lapangan (info, harga, lokasi, dan tombol booking).

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../database/db_helper.dart';
import '../../models/lapangan.dart';
import '../../services/session_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/lenis_scroll.dart';
import '../../widgets/motion.dart';
import '../../widgets/scroll_word_reveal.dart';

class LapanganDetailScreen extends StatefulWidget {
  const LapanganDetailScreen({super.key});

  @override
  State<LapanganDetailScreen> createState() => _LapanganDetailScreenState();
}

class _LapanganDetailScreenState extends State<LapanganDetailScreen> {
  final _scroll = LenisScrollController();
  Lapangan? _l;
  bool _admin = false;
  bool _siap = false;
  int? _id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id == null) {
      // Data dikirim lewat arguments (materi Minggu 6)
      _id = ModalRoute.of(context)!.settings.arguments as int;
      _muat();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    final sesi = await SessionService.baca();
    final l = await DbHelper.instance.getLapanganById(_id!);
    if (!mounted) return;
    setState(() {
      _admin = sesi?.role == Role.admin;
      _l = l;
      _siap = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_siap || _l == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final l = _l!;
    final titik = LatLng(l.latitude, l.longitude);

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          ScrollWordReveal(l.nama, style: AppText.hero),
          const SizedBox(height: 10),
          Text('${l.namaJenis}, ${rupiah(l.hargaPerJam)} per jam',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.aksen))
              .masuk(3),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.place_outlined, size: 18, color: AppColors.peta),
            const SizedBox(width: 6),
            Expanded(child: Text(l.alamat, style: AppText.redup)),
          ]).masuk(4),
          if (l.deskripsi.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(l.deskripsi, style: AppText.redup).masuk(5),
          ],
          const SizedBox(height: 28),
          const ScrollWordReveal('Lokasi di peta', style: AppText.bagian),
          const SizedBox(height: 12),
          // F6: titik lokasi lapangan di peta
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.garis, width: 1.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12.5),
              child: SizedBox(
                height: 220,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: titik,
                    initialZoom: 15,
                    // zoom lewat roda mouse dimatikan agar halaman tetap bisa di-scroll
                    interactionOptions: InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.scrollWheelZoom,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.booking_lapangan',
                    ),
                    MarkerLayer(markers: [
                      Marker(
                        point: titik,
                        width: 40,
                        height: 40,
                        child: const Icon(Icons.location_on,
                            color: AppColors.peta, size: 40),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ).masuk(),
          const SizedBox(height: 28),
          const ScrollWordReveal('Jadwal', style: AppText.bagian),
          const SizedBox(height: 8),
          Text(
              'Buka setiap hari ${fmtMenit(Operasional.buka)} - ${fmtMenit(Operasional.tutup)} (dini hari). '
              'Jam tersedia dibuat otomatis, booking bisa 1 sampai ${Operasional.maksDurasiJam} jam.',
              style: AppText.redup),
          const SizedBox(height: 16),
          if (!_admin)
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: () async {
                  await Navigator.pushNamed(context, '/booking-form',
                      arguments: {'idLapangan': l.id!});
                  _muat();
                },
                icon: const Icon(Icons.event_available),
                label: const Text('Pilih jam & booking'),
              ),
            ),
        ],
      ),
    );
  }
}
