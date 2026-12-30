// Pengaturan admin: menyimpan teks QRIS statis toko untuk pembayaran.

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../database/db_helper.dart';
import '../../theme/app_theme.dart';
import '../../utils/qris.dart';
import '../../utils/notif.dart';

/// Admin menempelkan teks QRIS statis toko. Aplikasi mengubahnya menjadi QRIS dinamis per booking.
class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({super.key});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  final _c = TextEditingController();
  String? _error;
  bool _siap = false;

  @override
  void initState() {
    super.initState();
    DbHelper.instance.getPengaturan('qris_payload').then((v) {
      if (!mounted) return;
      setState(() {
        _c.text = v;
        _siap = true;
      });
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final t = _c.text.trim();
    if (t.isNotEmpty && !Qris.valid(t)) {
      setState(() => _error =
          'Teks QRIS tidak valid. Pastikan disalin utuh (diawali 000201, CRC cocok).');
      return;
    }
    await DbHelper.instance.setPengaturan('qris_payload', t);
    if (!mounted) return;
    setState(() => _error = null);
    tampilNotif(context, t.isEmpty ? 'QRIS dihapus' : 'QRIS tersimpan', JenisNotif.sukses);
  }

  @override
  Widget build(BuildContext context) {
    final valid = Qris.valid(_c.text);
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Pembayaran')),
      body: !_siap
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                    'Tempel teks QRIS statis toko Anda. Cara mendapatkannya: scan QRIS toko dengan aplikasi pembaca QR biasa (bukan e-wallet), lalu salin teks hasilnya yang diawali 000201.',
                    style: AppText.redup),
                const SizedBox(height: 12),
                TextField(
                  controller: _c,
                  maxLines: 6,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Teks QRIS statis',
                    border: const OutlineInputBorder(),
                    errorText: _error,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.a(AppColors.aksen, .12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.aksen),
                  ),
                  child: Text(
                    valid && !Qris.isDemo(_c.text)
                        ? 'QRIS kustom aktif. Penyewa akan melihat QR milik toko Anda.'
                        : 'QRIS bawaan "${Qris.namaMerchantDemo}" sedang aktif. Tempel teks QRIS toko jika ingin menggantinya.',
                    style: const TextStyle(color: AppColors.teks),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() {
                      _c.text = Qris.demoStatis;
                      _error = null;
                    }),
                    icon: const Icon(Icons.auto_fix_high, size: 18),
                    label: const Text('Isi dengan QRIS bawaan'),
                  ),
                ),
                const SizedBox(height: 4),
                if (valid) ...[
                  const Text('Pratinjau QR statis (untuk dicocokkan dengan QR asli):',
                      style: AppText.redup),
                  const SizedBox(height: 8),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      color: Colors.white,
                      child: QrImageView(
                          data: _c.text.trim(), size: 200, backgroundColor: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                SizedBox(
                  height: 48,
                  child: FilledButton(onPressed: _simpan, child: const Text('Simpan')),
                ),
              ],
            ),
    );
  }
}
