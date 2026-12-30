// Daftar postingan sparing dengan filter tab.

import 'package:flutter/material.dart';
import '../../database/db_helper.dart';
import '../../models/sparing.dart';
import '../../services/session_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/lenis_scroll.dart';
import '../../widgets/motion.dart';
import '../../widgets/scroll_word_reveal.dart';
import '../../widgets/sparing_card.dart';

class SparingListScreen extends StatefulWidget {
  const SparingListScreen({super.key});

  @override
  State<SparingListScreen> createState() => _SparingListScreenState();
}

class _SparingListScreenState extends State<SparingListScreen> {
  final _scroll = LenisScrollController();
  List<Sparing> _semua = [];
  List<Map<String, Object?>> _jenis = [];
  int? _idJenis;
  int _tab = 0; // 0 = terbuka, 1 = milik saya (admin: semua)
  Sesi? _sesi;
  bool _loading = true;

  bool get _admin => _sesi?.role == Role.admin;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    _sesi = await SessionService.baca();
    _jenis = await DbHelper.instance.getJenis();
    await _muat();
  }

  Future<void> _muat() async {
    final data = await DbHelper.instance.getSparing();
    if (!mounted) return;
    setState(() {
      _semua = data;
      _loading = false;
    });
  }

  List<Sparing> get _tampil {
    Iterable<Sparing> d = _semua;
    if (_idJenis != null) d = d.where((s) => s.idJenis == _idJenis);
    if (_tab == 0) {
      d = d.where((s) => s.status == StatusSparing.terbuka);
    } else if (!_admin) {
      final saya = _sesi?.id;
      d = d.where((s) => s.idUserA == saya || s.idUserB == saya);
    }
    final hasil = d.toList();
    // Yang masih aktif di atas, lalu urut waktu terdekat.
    hasil.sort((a, b) {
      if (a.aktif != b.aktif) return a.aktif ? -1 : 1;
      return a.waktuMulai.compareTo(b.waktuMulai);
    });
    return hasil;
  }

  Future<void> _buka(String rute, [Object? args]) async {
    await Navigator.pushNamed(context, rute, arguments: args);
    _muat();
  }

  Widget _chip(String label, bool terpilih, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: terpilih,
        showCheckmark: false,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.aksen,
        backgroundColor: AppColors.a(AppColors.lantaiGelap, .5),
        side: BorderSide(
            color: terpilih ? AppColors.aksen : AppColors.garis, width: 1.5),
        labelStyle: TextStyle(
            fontWeight: FontWeight.w700,
            color: terpilih ? AppColors.tinta : AppColors.teks),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _tampil;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _buka('/sparing-form'),
        icon: const Icon(Icons.add),
        label: const Text('Cari lawan'),
      ),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ScrollWordReveal('Cari lawan sparing untuk timmu',
                        style: AppText.hero),
                    const SizedBox(height: 10),
                    const Text(
                      'Pasang jadwal, tunggu tim lain menantang, lalu hubungi mereka lewat WhatsApp.',
                      style: AppText.redup,
                    ).masuk(3),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: Row(children: [
                  _chip('Terbuka', _tab == 0, () => setState(() => _tab = 0)),
                  _chip(_admin ? 'Semua (admin)' : 'Postingan saya', _tab == 1,
                      () => setState(() => _tab = 1)),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  children: [
                    _chip('Semua olahraga', _idJenis == null,
                        () => setState(() => _idJenis = null)),
                    for (final j in _jenis)
                      _chip(j['nama'] as String, _idJenis == j['id'],
                          () => setState(() => _idJenis = j['id'] as int)),
                  ],
                ),
              ),
            ),
            if (_loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (data.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                    icon: Icons.groups_outlined,
                    pesan: _tab == 0
                        ? 'Belum ada tim yang mencari lawan.\nJadi yang pertama, tekan "Cari lawan".'
                        : 'Belum ada postingan sparing'),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => SparingCard(
                    index: i,
                    sparing: data[i],
                    idSaya: _sesi?.id,
                    onTap: () => _buka('/sparing-detail', data[i].id),
                  ),
                  childCount: data.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
      ),
    );
  }
}
