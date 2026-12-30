// Efek kartu naik sedikit saat disentuh atau di-hover (berguna di web).

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Kartu dengan efek hover (web/desktop): terangkat, sedikit membesar,
/// garis tepi berubah jadi aksen. Di HP, efeknya berupa tekan (mengecil).
class HoverLift extends StatefulWidget {
  const HoverLift({
    super.key,
    required this.child,
    this.onTap,
    this.margin = EdgeInsets.zero,
    this.radius = 14,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets margin;
  final double radius;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hover = false;
  bool _down = false;
  static const _dur = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    final skala = _down ? 0.98 : (_hover ? 1.02 : 1.0);
    return Padding(
      padding: widget.margin,
      child: MouseRegion(
        cursor: widget.onTap == null
            ? MouseCursor.defer
            : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() {
          _hover = false;
          _down = false;
        }),
        child: GestureDetector(
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _down = true),
          onTapUp: (_) => setState(() => _down = false),
          onTapCancel: () => setState(() => _down = false),
          child: AnimatedSlide(
            duration: _dur,
            curve: Curves.easeOutCubic,
            offset: Offset(0, _hover ? -0.03 : 0),
            child: AnimatedScale(
              duration: _dur,
              curve: Curves.easeOutCubic,
              scale: skala,
              child: AnimatedContainer(
                duration: _dur,
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  gradient: _hover ? AppColors.gradKartuHover : AppColors.gradKartu,
                  borderRadius: BorderRadius.circular(widget.radius),
                  border: Border.all(
                      color: _hover ? AppColors.aksen : AppColors.garis,
                      width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.a(Colors.black, _hover ? .35 : .18),
                      blurRadius: _hover ? 26 : 10,
                      offset: Offset(0, _hover ? 14 : 5),
                    ),
                  ],
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
