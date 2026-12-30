// Komponen grafik (batang, garis, dan pie) yang digambar sendiri dengan CustomPainter, untuk dashboard admin.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/statistik.dart';

const _warnaBerhasil = Color(0xFF3F9E74);
const _warnaPending = Color(0xFFE0B25A);
const _warnaBatal = Color(0xFFC8594F);

num _maks(List<Titik> d) => d.fold<num>(0, (m, t) => t.nilai > m ? t.nilai : m);

Widget _kosong() => const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Text('Belum ada data',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.redup)),
    );

/// Bar chart horizontal: satu baris per lapangan.
class BarHorizontal extends StatelessWidget {
  final List<Titik> data;
  final String Function(num) format;
  final Color warna;
  const BarHorizontal({
    super.key,
    required this.data,
    required this.format,
    this.warna = AppColors.aksen,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return _kosong();
    final maks = _maks(data);
    return Column(
      children: [
        for (final d in data)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(children: [
              SizedBox(
                width: 110,
                child: Text(d.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: AppColors.teks)),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: maks == 0 ? 0.0 : d.nilai / maks,
                    minHeight: 12,
                    backgroundColor: AppColors.a(AppColors.lantaiGelap, .8),
                    color: warna,
                  ),
                ),
              ),
              SizedBox(
                width: 84,
                child: Text(format(d.nilai),
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.teks)),
              ),
            ]),
          ),
      ],
    );
  }
}

/// Bar chart vertikal dengan label sumbu X dan nilai di atas batang.
class BarVertikal extends StatelessWidget {
  final List<Titik> data;
  final String Function(num) format;
  const BarVertikal({super.key, required this.data, required this.format});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return _kosong();
    return SizedBox(
      height: 200,
      width: double.infinity,
      child: CustomPaint(painter: _BarPainter(data, format)),
    );
  }
}

/// Line chart tren: titik per bulan dengan nilai di atas setiap titik.
class GarisTren extends StatelessWidget {
  final List<Titik> data;
  final String Function(num) format;
  const GarisTren({super.key, required this.data, required this.format});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return _kosong();
    return SizedBox(
      height: 200,
      width: double.infinity,
      child: CustomPaint(painter: _GarisPainter(data, format)),
    );
  }
}

/// Pie chart status transaksi dengan keterangan persentase.
class PieStatus extends StatelessWidget {
  final Map<String, int> data;
  const PieStatus({super.key, required this.data});

  static const _warna = {
    'Berhasil': _warnaBerhasil,
    'Pending': _warnaPending,
    'Dibatalkan': _warnaBatal,
  };

  @override
  Widget build(BuildContext context) {
    final total = data.values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return _kosong();
    final kunci = data.keys.toList();
    final nilai = kunci.map((k) => data[k]!).toList();
    final warna = kunci.map((k) => _warna[k] ?? AppColors.aksen).toList();

    return Row(children: [
      SizedBox(
        width: 132,
        height: 132,
        child: CustomPaint(painter: _PiePainter(nilai, warna, total)),
      ),
      const SizedBox(width: 18),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < kunci.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: warna[i],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(kunci[i],
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.teks)),
                  ),
                  Text(
                    '${nilai[i]}  (${(nilai[i] * 100 / total).round()}%)',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.teks),
                  ),
                ]),
              ),
          ],
        ),
      ),
    ]);
  }
}

void _teks(Canvas c, String t, Offset pusat, Color warna,
    {bool tebal = false, double ukuran = 11, bool tengah = true}) {
  final tp = TextPainter(
    text: TextSpan(
        text: t,
        style: TextStyle(
            fontSize: ukuran,
            color: warna,
            fontWeight: tebal ? FontWeight.w700 : FontWeight.w500)),
    textDirection: TextDirection.ltr,
  )..layout();
  final x = tengah ? pusat.dx - tp.width / 2 : pusat.dx;
  tp.paint(c, Offset(x, pusat.dy));
}

class _BarPainter extends CustomPainter {
  final List<Titik> data;
  final String Function(num) format;
  _BarPainter(this.data, this.format);

  @override
  void paint(Canvas canvas, Size size) {
    const bawah = 26.0;
    const atas = 22.0;
    final tinggi = size.height - bawah - atas;
    final garis = Paint()
      ..color = AppColors.garis
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = atas + tinggi * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), garis);
    }
    final maks = _maks(data);
    final slot = size.width / data.length;
    final lebar = math.min(slot * 0.5, 40.0);
    final isi = Paint()..color = AppColors.aksen;
    for (var i = 0; i < data.length; i++) {
      final h = maks == 0 ? 0.0 : tinggi * data[i].nilai / maks;
      final x = slot * i + (slot - lebar) / 2;
      final rect = Rect.fromLTWH(x, atas + tinggi - h, lebar, h);
      canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(5)), isi);
      final pusatX = slot * i + slot / 2;
      _teks(canvas, data[i].label, Offset(pusatX, size.height - bawah + 8),
          AppColors.redup);
      if (data[i].nilai > 0) {
        _teks(canvas, format(data[i].nilai),
            Offset(pusatX, atas + tinggi - h - 16), AppColors.teks,
            tebal: true);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter old) => old.data != data;
}

class _GarisPainter extends CustomPainter {
  final List<Titik> data;
  final String Function(num) format;
  _GarisPainter(this.data, this.format);

  @override
  void paint(Canvas canvas, Size size) {
    const bawah = 26.0;
    const atas = 24.0;
    final tinggi = size.height - bawah - atas;
    final garis = Paint()
      ..color = AppColors.garis
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = atas + tinggi * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), garis);
    }
    final maks = math.max(_maks(data).toDouble(), 1.0);
    final slot = size.width / data.length;
    final titik = <Offset>[];
    for (var i = 0; i < data.length; i++) {
      final x = slot * i + slot / 2;
      final y = atas + tinggi - tinggi * data[i].nilai / maks;
      titik.add(Offset(x, y));
    }

    final area = Path()..moveTo(titik.first.dx, size.height - bawah);
    for (final p in titik) {
      area.lineTo(p.dx, p.dy);
    }
    area
      ..lineTo(titik.last.dx, size.height - bawah)
      ..close();
    canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.aksen.withAlpha(90),
              AppColors.aksen.withAlpha(0),
            ],
          ).createShader(Offset.zero & size));

    final ujung = Path()..moveTo(titik.first.dx, titik.first.dy);
    for (final p in titik.skip(1)) {
      ujung.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
        ujung,
        Paint()
          ..color = AppColors.aksen
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round);

    for (var i = 0; i < titik.length; i++) {
      canvas.drawCircle(titik[i], 5, Paint()..color = AppColors.kartu);
      canvas.drawCircle(titik[i], 3.5, Paint()..color = AppColors.aksen);
      _teks(canvas, format(data[i].nilai), Offset(titik[i].dx, titik[i].dy - 20),
          AppColors.teks, tebal: true);
      _teks(canvas, data[i].label, Offset(titik[i].dx, size.height - bawah + 8),
          AppColors.redup);
    }
  }

  @override
  bool shouldRepaint(covariant _GarisPainter old) => old.data != data;
}

class _PiePainter extends CustomPainter {
  final List<int> nilai;
  final List<Color> warna;
  final int total;
  _PiePainter(this.nilai, this.warna, this.total);

  @override
  void paint(Canvas canvas, Size size) {
    final pusat = size.center(Offset.zero);
    final r = math.min(size.width, size.height) / 2 - 2;
    final kotak = Rect.fromCircle(center: pusat, radius: r);
    var mulai = -math.pi / 2;
    for (var i = 0; i < nilai.length; i++) {
      final sapuan = 2 * math.pi * nilai[i] / total;
      if (sapuan > 0) {
        canvas.drawArc(kotak, mulai, sapuan, true, Paint()..color = warna[i]);
      }
      mulai += sapuan;
    }
    canvas.drawCircle(pusat, r * 0.58, Paint()..color = AppColors.kartu);
    _teks(canvas, '$total', pusat + const Offset(0, -12), AppColors.teks,
        tebal: true, ukuran: 18);
    _teks(canvas, 'transaksi', pusat + const Offset(0, 8), AppColors.redup,
        ukuran: 11);
  }

  @override
  bool shouldRepaint(covariant _PiePainter old) =>
      old.total != total || old.nilai.join(',') != nilai.join(',');
}
