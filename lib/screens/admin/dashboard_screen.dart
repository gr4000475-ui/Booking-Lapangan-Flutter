// Dashboard admin: kartu angka ringkasan (KPI), grafik transaksi, dan tren booking.

import 'package:flutter/material.dart';
import '../../database/db_helper.dart';
import '../../models/booking.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../utils/statistik.dart';
import '../../widgets/grafik_transaksi.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, int>? _r;
  List<Booking> _booking = [];
  bool _mingguan = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final r = await DbHelper.instance.ringkasan();
    final b = await DbHelper.instance.getBooking();
    if (!mounted) return;
    setState(() {
      _r = r;
      _booking = b;
    });
  }

  Widget _judul(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
        child: Text(t,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: AppColors.redup)),
      );

  Widget _panel(Widget anak) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.kartu,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.garis),
        ),
        child: anak,
      );

  Widget _grafik(String judul, String keterangan, Widget chart) => _panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(judul,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.teks)),
            const SizedBox(height: 2),
            Text(keterangan,
                style: const TextStyle(fontSize: 12, color: AppColors.redup)),
            const SizedBox(height: 16),
            chart,
          ],
        ),
      );

  Widget _kpi(String judul, String nilai, IconData ikon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.kartu,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.garis),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.a(AppColors.aksen, .14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(ikon, size: 16, color: AppColors.aksen),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(nilai,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.teks)),
                ),
                Text(judul,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.redup)),
              ],
            ),
          ),
        ]),
      );

  Widget _panelTren(List<Booking> b) => _panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tren transaksi',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.teks)),
                    const SizedBox(height: 2),
                    Text(
                        _mingguan
                            ? 'Jumlah booking 8 minggu terakhir'
                            : 'Jumlah booking 6 bulan terakhir',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.redup)),
                  ],
                ),
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Minggu')),
                  ButtonSegment(value: false, label: Text('Bulan')),
                ],
                selected: {_mingguan},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _mingguan = s.first),
              ),
            ]),
            const SizedBox(height: 16),
            GarisTren(
              data: _mingguan ? trenMingguan(b) : trenBulanan(b),
              format: (v) => '${v.round()}',
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final r = _r;
    final b = _booking;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ringkasan'),
        actions: [
          IconButton(
            tooltip: 'Pengaturan pembayaran (QRIS)',
            icon: const Icon(Icons.qr_code_2),
            onPressed: () => Navigator.pushNamed(context, '/pengaturan'),
          ),
        ],
      ),
      body: r == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _muat,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  _judul('ANGKA UTAMA'),
                  GridView.extent(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    maxCrossAxisExtent: 200,
                    mainAxisExtent: 66,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    children: [
                      _kpi('Total lapangan', '${r['lapangan']}',
                          Icons.sports_soccer_outlined),
                      _kpi('Total penyewa', '${r['penyewa']}',
                          Icons.people_outline),
                      _kpi('Total booking', '${r['booking']}',
                          Icons.receipt_long_outlined),
                      _kpi('Pendapatan lunas', rupiah(r['pendapatan']!),
                          Icons.payments_outlined),
                    ],
                  ),
                  _judul('GRAFIK'),
                  _grafik(
                    'Jumlah transaksi per lapangan',
                    'Lapangan yang paling banyak disewa',
                    BarHorizontal(
                      data: transaksiPerLapangan(b),
                      format: (v) => '${v.round()}x',
                    ),
                  ),
                  const SizedBox(height: 12),
                  _grafik(
                    'Total pendapatan per lapangan',
                    'Lapangan dengan pendapatan terbesar (booking lunas)',
                    BarHorizontal(
                      data: pendapatanPerLapangan(b),
                      format: (v) => rupiah(v.round()),
                      warna: AppColors.teks,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _panelTren(b),
                  const SizedBox(height: 12),
                  const SizedBox(height: 12),
                  _grafik(
                    'Jam penyewaan teramai',
                    'Jam mulai yang paling banyak dipesan',
                    BarVertikal(
                      data: jamTeramai(b),
                      format: (v) => '${v.round()}',
                    ),
                  ),
                  const SizedBox(height: 12),
                  _grafik(
                    'Status transaksi',
                    'Berhasil: dikonfirmasi & selesai. Pending: menunggu. '
                        'Dibatalkan: dibatalkan, ditolak, kedaluwarsa.',
                    PieStatus(data: statusTransaksi(b)),
                  ),
                ],
              ),
            ),
    );
  }
}
