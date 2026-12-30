// Label kecil berwarna untuk menampilkan status booking.

import 'package:flutter/material.dart';
import '../utils/constants.dart';

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  Color get _warna {
    switch (status) {
      case StatusBooking.menunggu:
        return Colors.white;
      case StatusBooking.dikonfirmasi:
        return Color(0xFF7FB3E0);
      case StatusBooking.selesai:
        return Color(0xFF4CC38A);
      case StatusBooking.ditolak:
        return Color(0xFFE06B5E);
      case StatusBooking.dibatalkan:
      case StatusBooking.kedaluwarsa:
        return Color(0xFF8A98A8);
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
      child: Text(status,
          style: TextStyle(color: _warna, fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }
}
