// Controller scroll yang dibuat lebih halus (efek smooth scroll).

import 'package:flutter/material.dart';

/// Padanan Lenis di Flutter: roda mouse / trackpad tidak lagi "melompat"
/// tetapi meluncur halus menuju posisi tujuan.
/// Sentuhan di HP tidak diubah (tetap memakai fisika scroll bawaan).
///
/// Pakai: final _scroll = LenisScrollController();
///        ListView(controller: _scroll, ...)  /  CustomScrollView(controller: _scroll, ...)
class LenisScrollController extends ScrollController {
  LenisScrollController({
    this.duration = const Duration(milliseconds: 700),
    this.curve = Curves.easeOutCubic,
    this.wheelMultiplier = 1.0,
  });

  final Duration duration;
  final Curve curve;
  final double wheelMultiplier;

  @override
  ScrollPosition createScrollPosition(ScrollPhysics physics,
      ScrollContext context, ScrollPosition? oldPosition) {
    return _LenisPosition(
      physics: physics,
      context: context,
      initialPixels: initialScrollOffset,
      keepScrollOffset: keepScrollOffset,
      oldPosition: oldPosition,
      debugLabel: debugLabel,
      duration: duration,
      curve: curve,
      multiplier: wheelMultiplier,
    );
  }
}

class _LenisPosition extends ScrollPositionWithSingleContext {
  _LenisPosition({
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
    required this.duration,
    required this.curve,
    required this.multiplier,
  });

  final Duration duration;
  final Curve curve;
  final double multiplier;

  double _target = 0;
  DateTime? _terakhir;

  @override
  void pointerScroll(double delta) {
    if (delta == 0) return;
    final sekarang = DateTime.now();
    final masihBergerak =
        _terakhir != null && sekarang.difference(_terakhir!) < duration;
    // Tick roda berikutnya menambah tujuan yang lama, bukan posisi saat ini.
    final dasar = masihBergerak ? _target : pixels;
    _target = (dasar + delta * multiplier)
        .clamp(minScrollExtent, maxScrollExtent)
        .toDouble();
    _terakhir = sekarang;
    if ((_target - pixels).abs() < 0.5) return;
    animateTo(_target, duration: duration, curve: curve);
  }
}
