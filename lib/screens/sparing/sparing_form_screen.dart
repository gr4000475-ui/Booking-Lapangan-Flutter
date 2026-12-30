// Form membuat postingan cari lawan (sparing).

import 'package:flutter/material.dart';
import '../../database/db_helper.dart';
import '../../models/lapangan.dart';
import '../../models/sparing.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../utils/whatsapp.dart';
import '../../utils/notif.dart';

/// Tim A membuat postingan "cari lawan sparing".
class SparingFormScreen extends StatefulWidget {
  const SparingFormScreen({super.key});

  @override
  State<SparingFormScreen> createState() => _SparingFormScreenState();
}

class _SparingFormScreenState extends State<SparingFormScreen> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _wa = TextEditingController();
  final _catatan = TextEditingController();

  List<Map<String, Object?>> _jenis = [];
  List<Lapangan> _lapangan = [];
  int? _idJenis;
  int? _idLapangan; // null = belum ditentukan
  DateTime _tanggal = DateTime.now();
  int _jam = 19 * 60;
  String _level = LevelSparing.semua[1];
  bool _loading = true;
  bool _simpan = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _nama.dispose();
    _wa.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final j = await DbHelper.instance.getJenis();
    if (!mounted) return;
    setState(() {
      _jenis = j;
      _idJenis = j.isEmpty ? null : j.first['id'] as int;
    });
    await _muatLapangan();
  }

  Future<void> _muatLapangan() async {
    final l = await DbHelper.instance.getLapangan(idJenis: _idJenis);
    if (!mounted) return;
    setState(() {
      _lapangan = l;
      _idLapangan = null;
      _loading = false;
    });
  }

  Future<void> _pilihTanggal() async {
    final hariIni = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(hariIni.year, hariIni.month, hariIni.day),
      lastDate: hariIni.add(const Duration(days: Operasional.maksHariKeDepan)),
    );
    if (d != null) setState(() => _tanggal = d);
  }

  Future<void> _kirim() async {
    if (!_form.currentState!.validate() || _idJenis == null) return;
    final tgl = fmtTanggal(_tanggal);
    if (waktuDari(tgl, _jam).isBefore(DateTime.now())) {
      tampilNotif(context, 'Waktu sudah lewat', JenisNotif.gagal);
      return;
    }
    setState(() => _simpan = true);
    tampilNotif(context, 'Memasang postingan...', JenisNotif.proses);
    final r = await DbHelper.instance.buatSparing(
      namaTim: _nama.text.trim(),
      wa: _wa.text.trim(),
      idJenis: _idJenis!,
      idLapangan: _idLapangan,
      tanggal: tgl,
      mulaiMenit: _jam,
      level: _level,
      catatan: _catatan.text.trim(),
    );
    if (!mounted) return;
    setState(() => _simpan = false);
    if (r.error != null) {
      tampilNotif(context, r.error!, JenisNotif.gagal);
      return;
    }
    tampilNotif(context, 'Postingan sparing dibuat', JenisNotif.sukses);
    Navigator.pop(context, true);
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t,
            style: const TextStyle(
                fontWeight: FontWeight.w800, color: AppColors.teks)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cari lawan sparing')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  const Text(
                    'Nomor WhatsApp akan tampil di postingan agar tim lain bisa menghubungi kamu.',
                    style: AppText.redup,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nama,
                    maxLength: 40,
                    textCapitalization: TextCapitalization.words,
                    decoration: fieldDeco('Nama tim', Icons.groups_outlined),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'Nama tim minimal 2 karakter'
                        : null,
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _wa,
                    keyboardType: TextInputType.phone,
                    decoration: fieldDeco(
                        'Nomor WhatsApp (08xxxxxxxxxx)', Icons.phone_outlined),
                    validator: validasiWa,
                  ),
                  _label('Jenis olahraga'),
                  DropdownButtonFormField<int>(
                    value: _idJenis,
                    dropdownColor: AppColors.kartu,
                    decoration: fieldDeco('Jenis olahraga', Icons.sports),
                    items: [
                      for (final j in _jenis)
                        DropdownMenuItem(
                            value: j['id'] as int,
                            child: Text(j['nama'] as String)),
                    ],
                    onChanged: (v) {
                      setState(() => _idJenis = v);
                      _muatLapangan();
                    },
                  ),
                  _label('Lapangan (opsional)'),
                  DropdownButtonFormField<int?>(
                    value: _idLapangan,
                    isExpanded: true,
                    dropdownColor: AppColors.kartu,
                    decoration: fieldDeco('Lapangan', Icons.place_outlined),
                    items: [
                      const DropdownMenuItem<int?>(
                          value: null, child: Text('Belum ditentukan')),
                      for (final l in _lapangan)
                        DropdownMenuItem<int?>(
                            value: l.id,
                            child: Text(l.nama, overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) => setState(() => _idLapangan = v),
                  ),
                  _label('Kapan mau main?'),
                  Row(children: [
                    Expanded(
                      flex: 3,
                      child: OutlinedButton.icon(
                        onPressed: _pilihTanggal,
                        icon: const Icon(Icons.event, size: 18),
                        label: Text(fmtTanggalIndo(fmtTanggal(_tanggal))),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                          foregroundColor: AppColors.teks,
                          side: const BorderSide(
                              color: AppColors.garis, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<int>(
                        value: _jam,
                        dropdownColor: AppColors.kartu,
                        decoration: fieldDeco('Jam', Icons.schedule),
                        items: [
                          for (var m = Operasional.buka; m <= 1440; m += 60)
                            DropdownMenuItem(value: m, child: Text(fmtMenit(m))),
                        ],
                        onChanged: (v) => setState(() => _jam = v ?? _jam),
                      ),
                    ),
                  ]),
                  _label('Level permainan'),
                  Wrap(spacing: 8, children: [
                    for (final l in LevelSparing.semua)
                      ChoiceChip(
                        label: Text(l),
                        selected: _level == l,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _level = l),
                        selectedColor: AppColors.aksen,
                        backgroundColor:
                            AppColors.a(AppColors.lantaiGelap, .5),
                        side: BorderSide(
                            color: _level == l
                                ? AppColors.aksen
                                : AppColors.garis,
                            width: 1.5),
                        labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _level == l
                                ? AppColors.tinta
                                : AppColors.teks),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                  ]),
                  _label('Catatan (opsional)'),
                  TextFormField(
                    controller: _catatan,
                    maxLines: 3,
                    maxLength: 300,
                    decoration: fieldDeco(
                        'Mis. cari lawan seimbang, patungan sewa lapangan',
                        Icons.notes),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _simpan ? null : _kirim,
                    child: _simpan
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Pasang postingan'),
                  ),
                ],
              ),
            ),
    );
  }
}
