// Animasi kata muncul satu per satu saat halaman di-scroll.

import 'package:flutter/material.dart';

/// Padanan GSAP SplitText + ScrollTrigger: judul dipecah per kata dan
/// muncul satu per satu (naik dari balik "topeng") saat judul masuk layar.
///
/// Dipicu ketika bagian atas judul melewati [triggerAt] tinggi layar
/// (0.88 = 88% dari atas, mirip start: "top 88%"). Hanya berjalan sekali.
class ScrollWordReveal extends StatefulWidget {
  const ScrollWordReveal(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.stagger = const Duration(milliseconds: 70),
    this.wordDuration = const Duration(milliseconds: 650),
    this.triggerAt = 0.88,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final Duration stagger;
  final Duration wordDuration;
  final double triggerAt;

  @override
  State<ScrollWordReveal> createState() => _ScrollWordRevealState();
}

class _ScrollWordRevealState extends State<ScrollWordReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late List<String> _kata;
  ScrollPosition? _pos;
  bool _sudah = false;

  List<String> _pecah(String t) =>
      t.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

  Duration get _total =>
      widget.wordDuration + widget.stagger * (_kata.length - 1);

  @override
  void initState() {
    super.initState();
    _kata = _pecah(widget.text);
    _c = AnimationController(vsync: this, duration: _total);
  }

  @override
  void didUpdateWidget(ScrollWordReveal old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _kata = _pecah(widget.text);
      _c.duration = _total;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = Scrollable.maybeOf(context)?.position;
    if (p != _pos) {
      _pos?.removeListener(_cek);
      _pos = p;
      _pos?.addListener(_cek);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _cek());
  }

  @override
  void dispose() {
    _pos?.removeListener(_cek);
    _c.dispose();
    super.dispose();
  }

  void _cek() {
    if (_sudah || !mounted) return;
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) return;
    final atas = ro.localToGlobal(Offset.zero).dy;
    final tinggi = MediaQuery.sizeOf(context).height;
    if (atas < tinggi * widget.triggerAt) {
      _sudah = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _c.value = 1;
      } else {
        _c.forward();
      }
    }
  }

  WrapAlignment get _rata => switch (widget.textAlign) {
        TextAlign.center => WrapAlignment.center,
        TextAlign.end || TextAlign.right => WrapAlignment.end,
        _ => WrapAlignment.start,
      };

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? DefaultTextStyle.of(context).style;
    final fs = style.fontSize ?? 16;
    final total = _total.inMilliseconds.toDouble();

    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: Wrap(
        alignment: _rata,
        spacing: fs * 0.26,
        children: [
          for (var i = 0; i < _kata.length; i++)
            _kataAnimasi(i, total, fs, style),
        ],
      ),
    );
  }

  Widget _kataAnimasi(int i, double total, double fs, TextStyle style) {
    final mulai = (widget.stagger.inMilliseconds * i) / total;
    final selesai =
        (mulai + widget.wordDuration.inMilliseconds / total).clamp(0.0, 1.0);
    final interval =
        Interval(mulai, selesai.toDouble(), curve: Curves.easeOutCubic);

    return AnimatedBuilder(
      animation: _c,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: fs * 0.1),
        child: Text(_kata[i], style: style),
      ),
      builder: (_, child) {
        final t = interval.transform(_c.value);
        return ClipRect(
          child: Transform.translate(
            offset: Offset(0, (1 - t) * fs * 1.3),
            child: Opacity(opacity: t, child: child),
          ),
        );
      },
    );
  }
}
