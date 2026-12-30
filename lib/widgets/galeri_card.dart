// Kartu satu item galeri, dengan link ke Instagram.

import 'package:flutter/material.dart';
import '../models/lapangan.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';
import '../utils/foto_lapangan.dart';
import '../utils/instagram.dart';
import '../utils/notif.dart';
import 'hover_lift.dart';
import 'motion.dart';
import 'sparing_card.dart' show ikonJenis;

/// "https://www.instagram.com/akun/" -> "@akun"
String? handleIg(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.pathSegments.isEmpty) return null;
  return '@${uri.pathSegments.first}';
}

/// Kartu galeri: panel foto stadion + tombol menuju Instagram.
/// Link: pakai link admin jika diisi, jika tidak pakai akun klub pemilik stadion.
class GaleriCard extends StatelessWidget {
  final Lapangan lapangan;
  final double? width;
  final int index;
  const GaleriCard({super.key, required this.lapangan, this.width, this.index = 0});

  @override
  Widget build(BuildContext context) {
    final l = lapangan;
    final stadion = infoStadion(l.nama);
    final foto = stadion?.foto;
    final igUrl = l.instagram.isNotEmpty ? l.instagram : (stadion?.ig ?? '');
    final handle = igUrl.isEmpty ? null : handleIg(igUrl);

    return HoverLift(
      margin: EdgeInsets.zero,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.garis, width: 1.2),
          gradient: AppColors.gradKartu,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 128,
              width: double.infinity,
              margin: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: AppColors.a(AppColors.lantaiGelap, .6),
                border: Border.all(color: AppColors.garis),
                image: foto == null
                    ? null
                    : DecorationImage(
                        image: AssetImage(foto), fit: BoxFit.cover),
              ),
              child: Stack(children: [
                if (foto == null)
                  Center(
                    child: Icon(ikonJenis(l.namaJenis),
                        size: 60, color: AppColors.a(AppColors.teks, .22)),
                  ),
                if (handle != null)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 160),
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.a(AppColors.lantaiGelap, .8),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.photo_camera_outlined,
                              size: 13, color: AppColors.aksen),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              handle,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.teks),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.teks)),
                  const SizedBox(height: 2),
                  Text('${l.namaJenis ?? '-'} • ${rupiah(l.hargaPerJam)}/jam',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.redup)),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        backgroundColor: igUrl.isEmpty
                            ? AppColors.a(AppColors.lantaiGelap, .8)
                            : AppColors.aksen,
                        foregroundColor:
                            igUrl.isEmpty ? AppColors.redup : AppColors.tinta,
                      ),
                      onPressed: () async {
                        if (igUrl.isEmpty) {
                          tampilNotif(context, 'Link Instagram belum tersedia',
                              JenisNotif.gagal);
                          return;
                        }
                        final ok = await bukaInstagram(igUrl);
                        if (!ok && context.mounted) {
                          tampilNotif(context, 'Instagram tidak bisa dibuka',
                              JenisNotif.gagal);
                        }
                      },
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: Text(
                          igUrl.isEmpty ? 'Belum tersedia' : 'Lihat foto di Instagram',
                          style: const TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).masuk(index);
  }
}
