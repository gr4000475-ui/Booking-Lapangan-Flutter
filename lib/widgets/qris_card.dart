// Kartu tampilan QRIS (QR code pembayaran).

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../utils/constants.dart';
import '../utils/qris.dart';

const _merahQris = Color(0xFFE2231A);

/// Kartu QRIS: header QRIS, nama merchant, NMID, kode QR, dan total nominal.
/// [payload] = QRIS statis (milik admin atau bawaan). Nominal disisipkan otomatis.
class QrisCard extends StatelessWidget {
  final String payload;
  final int nominal;
  final double ukuranQr;

  const QrisCard({
    super.key,
    required this.payload,
    required this.nominal,
    this.ukuranQr = 220,
  });

  @override
  Widget build(BuildContext context) {
    final dinamis = Qris.dinamis(payload, nominal);
    final info = Qris.info(payload);
    const hitam = TextStyle(color: Colors.black87);

    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 18, offset: Offset(0, 8)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header merah ala QRIS
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: _merahQris,
            child: const Row(
              children: [
                Text('QRIS',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5)),
                SizedBox(width: 10),
                Expanded(
                  child: Text('QR Code Standar\nPembayaran Nasional',
                      style: TextStyle(
                          color: Colors.white, fontSize: 10, height: 1.2)),
                ),
                Text('GPN',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Column(
              children: [
                Text(info.merchant.isEmpty ? 'Merchant' : info.merchant,
                    textAlign: TextAlign.center,
                    style: hitam.copyWith(
                        fontSize: 16, fontWeight: FontWeight.w800)),
                if (info.nmid.isNotEmpty)
                  Text('NMID: ${info.nmid}',
                      style: hitam.copyWith(fontSize: 12, color: Colors.black54)),
                const SizedBox(height: 8),
                if (dinamis != null)
                  QrImageView(
                    data: dinamis,
                    size: ukuranQr,
                    backgroundColor: Colors.white,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                    eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square, color: Colors.black),
                    dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: Colors.black),
                  )
                else
                  SizedBox(
                    height: ukuranQr,
                    child: const Center(
                        child: Text('QRIS tidak valid',
                            style: TextStyle(color: Colors.red))),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.black12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Text('Total bayar', style: hitam.copyWith(fontSize: 13)),
                const Spacer(),
                Text(rupiah(nominal),
                    style: hitam.copyWith(
                        fontSize: 18, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6),
            color: const Color(0xFFF2F2F2),
            child: const Text('Satu QRIS untuk semua aplikasi pembayaran',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: Colors.black54)),
          ),
        ],
      ),
    );
  }
}
