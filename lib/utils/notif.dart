// Notifikasi (SnackBar) berwarna: proses (kuning), sukses (hijau), dan gagal (merah).

import 'package:flutter/material.dart';

/// Jenis notifikasi: kuning = sedang diproses, hijau = berhasil, merah = gagal.
enum JenisNotif { proses, sukses, gagal }

const _warnaProses = Color(0xFFE0B25A); // kuning lembut
const _warnaSukses = Color(0xFF3F9E74); // hijau lembut
const _warnaGagal = Color(0xFFC8594F); // merah lembut
const _tintaProses = Color(0xFF1E1500); // teks gelap di atas kuning

/// Menampilkan notifikasi. Notifikasi "proses" tetap tampil sampai digantikan hasilnya.
void tampilNotif(BuildContext context, String pesan, JenisNotif jenis) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  final proses = jenis == JenisNotif.proses;
  final (warna, ikon, tinta) = switch (jenis) {
    JenisNotif.proses => (_warnaProses, Icons.hourglass_top, _tintaProses),
    JenisNotif.sukses => (_warnaSukses, Icons.check_circle_outline, Colors.white),
    JenisNotif.gagal => (_warnaGagal, Icons.error_outline, Colors.white),
  };
  messenger.showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: warna,
    duration: proses ? const Duration(seconds: 60) : const Duration(seconds: 4),
    content: Row(children: [
      if (proses)
        SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: tinta),
        )
      else
        Icon(ikon, color: tinta, size: 20),
      const SizedBox(width: 10),
      Expanded(
        child: Text(pesan,
            style: TextStyle(color: tinta, fontWeight: FontWeight.w600)),
      ),
    ]),
  ));
}

/// Hasil aksi: error != null -> merah, selain itu -> hijau dengan pesan sukses.
void tampilHasil(BuildContext context, String? error, String sukses) {
  if (error != null) {
    tampilNotif(context, error, JenisNotif.gagal);
  } else {
    tampilNotif(context, sukses, JenisNotif.sukses);
  }
}
