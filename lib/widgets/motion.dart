// Extension untuk memberi animasi masuk pada widget mana pun.

import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Animasi masuk ala Motion: memudar + naik. Pakai: Widget(...).masuk(index)
/// [index] membuat kartu muncul bergantian (maksimal 8 langkah jeda).
extension MasukAnimasi on Widget {
  Widget masuk([int index = 0]) => animate(
        delay: Duration(milliseconds: 70 * (index % 8)),
      )
          .fadeIn(duration: 450.ms, curve: Curves.easeOut)
          .slideY(
              begin: 0.12, end: 0, duration: 550.ms, curve: Curves.easeOutCubic);
}
