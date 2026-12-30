// Daftar lapangan dengan pencarian, filter jenis olahraga, dan aksi admin (tambah dan hapus).

import 'package:flutter/material.dart';
import '../../database/db_helper.dart';
import '../../models/lapangan.dart';
import '../../services/session_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/galeri_card.dart';
import '../../widgets/lapangan_card.dart';
import '../../widgets/lenis_scroll.dart';
import '../../widgets/motion.dart';
import '../../widgets/scroll_word_reveal.dart';
import '../../utils/notif.dart';

class LapanganListScreen extends StatefulWidget {
  const LapanganListScreen({super.key});

  @override
  State<LapanganListScreen> createState() => _LapanganListScreenState();
}

class _LapanganListScreenState extends State<LapanganListScreen> {
  final _scroll = LenisScrollController(); // smooth scroll ala Lenis
  List<Lapangan> _data = [];
  List<Map<String, Object?>> _jenis = [];
  int? _idJenis;
  String _kata = '';
  bool _admin = false;
  bool _loading = true;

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

  // Inisialisasi: baca role pengguna, ambil jenis olahraga, lalu muat lapangan.
  Future<void> _init() async {
    final sesi = await SessionService.baca();
    _admin = sesi?.role == Role.admin;
    _jenis = await DbHelper.instance.getJenis();
    await _muat();
  }

  // Mengambil daftar lapangan sesuai kata pencarian dan filter jenis olahraga.
  Future<void> _muat() async {
    final data =
        await DbHelper.instance.getLapangan(keyword: _kata, idJenis: _idJenis);
    if (!mounted) return;
    setState(() {
      _data = data;
      _loading = false;
    });
  }

  // Menampilkan dialog konfirmasi sebelum menghapus data lapangan.
  Future<void> _hapus(Lapangan l) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus lapangan?'),
        content: Text('"${l.nama}" akan dihapus.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (yakin != true) return;
    // Meminta DbHelper menghapus lapangan berdasarkan ID.
    final ok = await DbHelper.instance.deleteLapangan(l.id!);
    if (!mounted) return;
    if (!ok) {
      tampilNotif(context, 'Tidak bisa dihapus: lapangan sudah memiliki booking', JenisNotif.gagal);
    } else {
      tampilNotif(context, 'Lapangan dihapus', JenisNotif.sukses);
    }
    _muat();
  }

  // Membuka form tambah (tanpa parameter) atau form edit (dengan data lapangan).
  Future<void> _bukaForm([Lapangan? l]) async {
    await Navigator.pushNamed(context, '/lapangan-form', arguments: l);
    _muat();
  }

  // Widget kecil untuk filter jenis olahraga, dibuat sebagai ChoiceChip.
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

  // Menyusun halaman daftar, pencarian, filter, galeri, dan daftar lapangan.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Tombol tambah hanya muncul jika pengguna yang masuk memiliki role admin.
      floatingActionButton: _admin
          ? FloatingActionButton.extended(
              onPressed: () => _bukaForm(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah'),
            )
          : null,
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
                    const ScrollWordReveal('Temukan lapangan yang pas buat kamu',
                        style: AppText.hero),
                    const SizedBox(height: 10),
                    const Text(
                      'Cari berdasarkan nama atau jenis olahraga, lalu pilih jadwal yang masih kosong.',
                      style: AppText.redup,
                    ).masuk(3),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                // F4: pencarian
                // Kolom pencarian; setiap perubahan teks memuat ulang daftar.
                child: TextField(
                  decoration:
                      fieldDeco('Cari nama lapangan atau olahraga', Icons.search),
                  onChanged: (v) {
                    _kata = v;
                    _muat();
                  },
                ),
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
                    // Filter Semua menghapus filter jenis olahraga.
                    _chip('Semua', _idJenis == null, () {
                      _idJenis = null;
                      _muat();
                    }),
                    for (final j in _jenis)
                      _chip(j['nama'] as String, _idJenis == j['id'], () {
                        _idJenis = j['id'] as int;
                        _muat();
                      }),
                  ],
                ),
              ),
            ),
            if (!_loading && _data.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 8, 4),
                  child: Row(children: [
                    const Expanded(
                      child: Text('Intip lapangan di Instagram',
                          style: AppText.bagian),
                    ),
                    TextButton.icon(
                      onPressed: () => Navigator.pushNamed(context, '/galeri'),
                      icon: const Icon(Icons.grid_view, size: 18),
                      label: const Text('Semua'),
                    ),
                  ]),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 276,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: _data.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => GaleriCard(
                        lapangan: _data[i], width: 250, index: i),
                  ),
                ),
              ),
            ],
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: ScrollWordReveal('Lapangan tersedia',
                    style: AppText.bagian),
              ),
            ),
            if (_loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_data.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                    icon: Icons.sports_soccer,
                    pesan: 'Belum ada lapangan yang cocok'),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    // Ambil satu data lapangan dari list untuk ditampilkan sebagai kartu.
                    final l = _data[i];
                    return LapanganCard(
                      index: i,
                      lapangan: l,
                      onTap: () async {
                        await Navigator.pushNamed(context, '/lapangan-detail',
                            arguments: l.id);
                        _muat();
                      },
                      // Menu ubah/hapus hanya ditampilkan untuk admin.
                      trailing: _admin
                          ? PopupMenuButton<String>(
                              onSelected: (v) =>
                                  v == 'ubah' ? _bukaForm(l) : _hapus(l),
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'ubah', child: Text('Ubah')),
                                PopupMenuItem(
                                    value: 'hapus', child: Text('Hapus')),
                              ],
                            )
                          : null,
                    );
                  },
                  childCount: _data.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
      ),
    );
  }
}
