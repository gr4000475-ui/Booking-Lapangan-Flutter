// Kartu satu postingan sparing, beserta chip status-nya.

import 'package:flutter/material.dart';
import '../models/sparing.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';
import 'hover_lift.dart';
import 'motion.dart';

class SparingStatusChip extends StatelessWidget {
  final String status;
  const SparingStatusChip(this.status, {super.key});

  Color get _warna {
    switch (status) {
      case StatusSparing.terbuka:
        return Color(0xFF4CC38A);
      case StatusSparing.menunggu:
        return Colors.white;
      case StatusSparing.cocok:
        return Color(0xFF7FB3E0);
      default:
        return Color(0xFF8A98A8);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _warna.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _warna),
      ),
      child: Text(StatusSparing.label(status),
          style: TextStyle(
              color: _warna, fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }
}

IconData ikonJenis(String? namaJenis) {
  switch (namaJenis) {
    case 'Basket':
      return Icons.sports_basketball;
    case 'Voli':
      return Icons.sports_volleyball;
    case 'Badminton':
    case 'Tenis':
      return Icons.sports_tennis;
    default:
      return Icons.sports_soccer;
  }
}

class SparingCard extends StatelessWidget {
  final Sparing sparing;
  final int? idSaya;
  final VoidCallback onTap;
  final int index;
  const SparingCard({
    super.key,
    required this.sparing,
    required this.onTap,
    this.idSaya,
    this.index = 0,
  });

  String? get _peran {
    if (idSaya == null) return null;
    if (sparing.idUserA == idSaya) return 'Postingan kamu';
    if (sparing.idUserB == idSaya) return 'Kamu menantang';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final s = sparing;
    return HoverLift(
      onTap: onTap,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.a(AppColors.lantaiGelap, .5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.garis, width: 1.5),
                  ),
                  child: Icon(ikonJenis(s.namaJenis),
                      color: AppColors.aksen, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.namaTimA,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.teks)),
                      const SizedBox(height: 2),
                      Text('${s.namaJenis ?? '-'} • ${s.level}',
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.redup)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SparingStatusChip(s.status),
              ],
            ),
            const SizedBox(height: 12),
            Row(children: [
              const Icon(Icons.schedule, size: 16, color: AppColors.redup),
              const SizedBox(width: 6),
              Text('${fmtTanggalIndo(s.tanggal)} • ${fmtMenit(s.mulaiMenit)}',
                  style: const TextStyle(color: AppColors.teks)),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.place_outlined,
                  size: 16, color: AppColors.peta),
              const SizedBox(width: 6),
              Expanded(
                child: Text(s.namaLapangan ?? 'Lapangan belum ditentukan',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.redup)),
              ),
            ]),
            if (_peran != null) ...[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.aksen, width: 1.5),
                ),
                child: Text(_peran!,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.aksen)),
              ),
            ],
          ],
        ),
      ),
    ).masuk(index);
  }
}
