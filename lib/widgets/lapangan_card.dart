// Kartu satu lapangan pada daftar.

import 'package:flutter/material.dart';
import '../models/lapangan.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';
import '../utils/instagram.dart';
import 'hover_lift.dart';
import 'motion.dart';

class LapanganCard extends StatelessWidget {
  final Lapangan lapangan;
  final VoidCallback onTap;
  final Widget? trailing;
  final int index;
  const LapanganCard({
    super.key,
    required this.lapangan,
    required this.onTap,
    this.trailing,
    this.index = 0,
  });

  IconData get _ikon {
    switch (lapangan.namaJenis) {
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

  @override
  Widget build(BuildContext context) {
    return HoverLift(
      onTap: onTap,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.a(AppColors.lantaiGelap, .5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.garis, width: 1.5),
              ),
              child: Icon(_ikon, color: AppColors.aksen, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lapangan.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.teks)),
                  const SizedBox(height: 2),
                  Text(lapangan.alamat,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.redup)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border:
                              Border.all(color: AppColors.garis, width: 1.5),
                        ),
                        child: Text(lapangan.namaJenis ?? '-',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.teks)),
                      ),
                      const Spacer(),
                      Text(rupiah(lapangan.hargaPerJam),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.aksen)),
                      const Text(' /jam',
                          style:
                              TextStyle(fontSize: 12, color: AppColors.redup)),
                    ],
                  ),
                  if (lapangan.instagram.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () => bukaInstagram(lapangan.instagram),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.photo_camera_outlined, size: 16, color: AppColors.aksen),
                          SizedBox(width: 6),
                          Text('Lihat foto lapangan di Instagram',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.aksen)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    ).masuk(index);
  }
}
