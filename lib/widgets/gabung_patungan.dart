// Dialog untuk memasukkan kode patungan agar bergabung ke booking orang lain.

import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/sparing.dart' show fmtTanggalIndo;
import '../theme/app_theme.dart';
import '../utils/constants.dart';
import '../utils/notif.dart';

/// Dialog input kode patungan. Controller dibuang saat dialog ditutup.
class _KodeDialog extends StatefulWidget {
  const _KodeDialog();

  @override
  State<_KodeDialog> createState() => _KodeDialogState();
}

class _KodeDialogState extends State<_KodeDialog> {
  final _kode = TextEditingController();
  String? _galat;

  @override
  void dispose() {
    _kode.dispose();
    super.dispose();
  }

  void _lanjut() {
    final k = _kode.text.trim().toUpperCase();
    if (k.length != 6) {
      setState(() => _galat = 'Kode terdiri dari 6 karakter');
      return;
    }
    Navigator.pop(context, k);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Gabung patungan'),
      content: TextField(
        controller: _kode,
        autofocus: true,
        maxLength: 6,
        textCapitalization: TextCapitalization.characters,
        style: const TextStyle(
            fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 4),
        decoration: InputDecoration(
          labelText: 'Kode dari temanmu',
          counterText: '',
          errorText: _galat,
        ),
        onSubmitted: (_) => _lanjut(),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal')),
        FilledButton(onPressed: _lanjut, child: const Text('Lanjut')),
      ],
    );
  }
}

/// Alur lengkap: minta kode -> tampilkan ringkasan -> konfirmasi -> bergabung.
/// Mengembalikan id booking yang sebaiknya dibuka, atau null jika dibatalkan/gagal.
Future<int?> tampilkanGabungPatungan(BuildContext context) async {
  void info(String t, [JenisNotif jenis = JenisNotif.sukses]) => tampilNotif(context, t, jenis);

  final kode = await showDialog<String>(
      context: context, builder: (_) => const _KodeDialog());
  if (kode == null || !context.mounted) return null;

  final r = await DbHelper.instance.infoPatungan(kode);
  if (!context.mounted) return null;
  if (r.info == null) {
    info(r.error ?? 'Kode tidak ditemukan', JenisNotif.gagal);
    return null;
  }
  final p = r.info!;
  if (p.sudahGabung) return p.idBooking; // sudah anggota, langsung buka

  final ya = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(p.lapangan),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${fmtTanggalIndo(p.tanggal)}\n'
              '${fmtMenit(p.mulaiMenit)} - ${fmtMenit(p.selesaiMenit)}'),
          const SizedBox(height: 10),
          Text('Dibuat oleh ${p.pembuat}', style: AppText.redup),
          Text('Terisi ${p.terisi} dari ${p.jumlahOrang} orang',
              style: AppText.redup),
          const SizedBox(height: 10),
          Text('Bagianmu ${rupiah(p.tagihan)}',
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.aksen)),
          const Text('Dibayar bertahap: DP 50% lalu pelunasan.',
              style: AppText.redup),
          if (p.penuh || p.status != StatusBooking.menunggu) ...[
            const SizedBox(height: 10),
            Text(
                p.penuh
                    ? 'Patungan ini sudah penuh.'
                    : 'Patungan ini sudah tidak menerima anggota.',
                style: const TextStyle(color: AppColors.galat)),
          ],
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal')),
        FilledButton(
          onPressed: (p.penuh || p.status != StatusBooking.menunggu)
              ? null
              : () => Navigator.pop(ctx, true),
          child: const Text('Gabung'),
        ),
      ],
    ),
  );
  if (ya != true || !context.mounted) return null;

  info('Sedang bergabung...', JenisNotif.proses);
  final g = await DbHelper.instance.gabungPatungan(kode);
  if (!context.mounted) return null;
  if (g.error != null) {
    info(g.error!, JenisNotif.gagal);
    return null;
  }
  info('Berhasil bergabung. Silakan bayar bagianmu.');
  return g.idBooking;
}
