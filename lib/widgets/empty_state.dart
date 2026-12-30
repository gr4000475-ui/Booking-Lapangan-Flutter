// Tampilan kosong (ikon dan teks) saat data belum ada.

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String pesan;
  const EmptyState({super.key, required this.pesan, this.icon = Icons.inbox_outlined});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: AppColors.redup),
            const SizedBox(height: 12),
            Text(pesan,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.redup, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
