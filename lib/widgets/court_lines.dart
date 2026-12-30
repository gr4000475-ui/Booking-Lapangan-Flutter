// Menggambar garis lapangan sebagai latar belakang dekoratif (CustomPainter).

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Menggambar marka lapangan (garis tepi, garis tengah, lingkaran, kotak gawang).
/// [progress] 0..1 = seberapa panjang garis sudah "ditarik".
class CourtLinesPainter extends CustomPainter {
  CourtLinesPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final outer = Rect.fromLTRB(20, 48, w - 20, h - 48);
    final boxW = outer.width * 0.56;
    final boxH = outer.height * 0.13;
    final boxLeft = outer.left + (outer.width - boxW) / 2;
    final r = w * 0.14;

    final paths = <Path>[
      Path()..addRect(outer),
      Path()
        ..moveTo(outer.left, outer.center.dy)
        ..lineTo(outer.right, outer.center.dy),
      Path()..addOval(Rect.fromCircle(center: outer.center, radius: w * 0.2)),
      Path()..addRect(Rect.fromLTWH(boxLeft, outer.top, boxW, boxH)),
      Path()..addRect(Rect.fromLTWH(boxLeft, outer.bottom - boxH, boxW, boxH)),
      Path()
        ..addArc(
            Rect.fromCircle(
                center: Offset(outer.center.dx, outer.top + boxH), radius: r),
            0,
            math.pi),
      Path()
        ..addArc(
            Rect.fromCircle(
                center: Offset(outer.center.dx, outer.bottom - boxH),
                radius: r),
            math.pi,
            math.pi),
    ];

    for (final p in paths) {
      for (final m in p.computeMetrics()) {
        canvas.drawPath(m.extractPath(0, m.length * progress), paint);
      }
    }
  }

  @override
  bool shouldRepaint(CourtLinesPainter old) =>
      old.progress != progress || old.color != color;
}

/// Latar layar masuk: gradasi lantai court + garis lapangan yang digambar perlahan.
class CourtBackdrop extends StatelessWidget {
  const CourtBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tanpaAnimasi = MediaQuery.disableAnimationsOf(context);
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.lantai, AppColors.lantaiGelap],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: tanpaAnimasi ? 1.0 : 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 2400),
                  curve: Curves.easeInOutCubic,
                  builder: (_, v, __) => CustomPaint(
                    painter: CourtLinesPainter(
                        progress: v, color: AppColors.a(Colors.white, .14)),
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
