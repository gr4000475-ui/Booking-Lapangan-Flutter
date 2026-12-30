// Detail postingan sparing dan aksinya: menantang, menerima atau menolak, membatalkan, dan menghubungi WhatsApp.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../database/db_helper.dart';
import '../../models/sparing.dart';
import '../../services/session_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../utils/whatsapp.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/sparing_card.dart';
import '../../utils/notif.dart';

/// Dialog data tim penantang (Tim B). Controller dibuang saat dialog ditutup.
class _TantangDialog extends StatefulWidget {
  const _TantangDialog();

  @override
  State<_TantangDialog> createState() => _TantangDialogState();
}

class _TantangDialogState extends State<_TantangDialog> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _wa = TextEditingController();

  @override
  void dispose() {
    _nama.dispose();
    _wa.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tantang tim ini'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nama,
              maxLength: 40,
              textCapitalization: TextCapitalization.words,
              decoration: fieldDeco('Nama tim kamu', Icons.groups_outlined),
              validator: (v) => (v == null || v.trim().length < 2)
                  ? 'Nama tim minimal 2 karakter'
                  : null,
            ),
            const SizedBox(height: 4),
            TextFormField(
              controller: _wa,
              keyboardType: TextInputType.phone,
              decoration: fieldDeco('Nomor WhatsApp', Icons.phone_outlined),
              validator: validasiWa,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal')),
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.pop<(String, String)>(
                  context, (_nama.text.trim(), _wa.text.trim()));
            }
          },
          child: const Text('Kirim tantangan'),
        ),
      ],
    );
  }
}

class SparingDetailScreen extends StatefulWidget {
  const SparingDetailScreen({super.key});

  @override
  State<SparingDetailScreen> createState() => _SparingDetailScreenState();
}

class _SparingDetailScreenState extends State<SparingDetailScreen> {
  int? _id;
  Sparing? _s;
  Sesi? _sesi;
  bool _loading = true;
  bool _proses = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id == null) {
      _id = ModalRoute.of(context)!.settings.arguments as int;
      _muat();
    }
  }

  Future<void> _muat() async {
    final sesi = await SessionService.baca();
    final s = await DbHelper.instance.getSparingById(_id!);
    if (!mounted) return;
    setState(() {
      _sesi = sesi;
      _s = s;
      _loading = false;
    });
  }

  void _info(String pesan, [JenisNotif jenis = JenisNotif.sukses]) => tampilNotif(context, pesan, jenis);

  /// Menjalankan aksi ke server, menampilkan hasilnya, lalu memuat ulang data.
  Future<void> _jalankan(Future<String?> Function() aksi, String sukses) async {
    if (!mounted) return;
    setState(() => _proses = true);
    tampilNotif(context, 'Memproses...', JenisNotif.proses);
    final err = await aksi();
    if (!mounted) return;
    setState(() => _proses = false);
    tampilHasil(context, err, sukses);
    await _muat();
  }

  Future<bool> _konfirmasi(String judul, String isi, String tombol) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(judul),
        content: Text(isi),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Kembali')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tombol)),
        ],
      ),
    );
    return ya == true;
  }

  Future<void> _tantang() async {
    final hasil = await showDialog<(String, String)>(
        context: context, builder: (_) => const _TantangDialog());
    if (hasil == null || !mounted) return;
    await _jalankan(
        () => DbHelper.instance.tantangSparing(_s!.id, hasil.$1, hasil.$2),
        'Tantangan terkirim. Tunggu jawaban dari ${_s!.namaTimA}.');
  }

  Future<void> _hubungi(String nomor, String namaTujuan) async {
    final s = _s!;
    final pesan =
        'Halo $namaTujuan, saya lihat sparing ${s.namaJenis ?? ''} kalian '
        '(${fmtTanggalIndo(s.tanggal)}, ${fmtMenit(s.mulaiMenit)}) '
        'di aplikasi Booking Lapangan.';
    final ok = await bukaWhatsApp(nomor, pesan);
    if (!ok && mounted) {
      await Clipboard.setData(ClipboardData(text: '+$nomor'));
      _info('WhatsApp tidak bisa dibuka. Nomor disalin ke clipboard.', JenisNotif.gagal);
    }
  }

  Widget _kotak(List<Widget> anak, {Color? garis}) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.kartu,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: garis ?? AppColors.garis, width: 1.5),
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: anak),
      );

  Widget _baris(IconData ikon, String label, String nilai) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(ikon, size: 20, color: AppColors.redup),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.redup)),
                  const SizedBox(height: 2),
                  Text(nilai,
                      style: const TextStyle(
                          fontSize: 15, color: AppColors.teks)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _kontak(String judul, String nama, String nomor) {
    return _kotak([
      Text(judul,
          style: const TextStyle(
              fontWeight: FontWeight.w800, color: AppColors.teks)),
      const SizedBox(height: 10),
      Row(children: [
        const Icon(Icons.groups_outlined, size: 20, color: AppColors.redup),
        const SizedBox(width: 10),
        Expanded(
            child: Text(nama,
                style: const TextStyle(
                    fontSize: 16, color: AppColors.teks))),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        const Icon(Icons.phone_outlined, size: 20, color: AppColors.redup),
        const SizedBox(width: 10),
        Expanded(
            child: SelectableText(tampilWa(nomor),
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.teks))),
        IconButton(
          tooltip: 'Salin nomor',
          icon: const Icon(Icons.copy, size: 20),
          color: AppColors.redup,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: '+$nomor'));
            if (mounted) _info('Nomor disalin');
          },
        ),
      ]),
      const SizedBox(height: 10),
      FilledButton.icon(
        onPressed: () => _hubungi(nomor, nama),
        icon: const Icon(Icons.chat, size: 18),
        label: const Text('Chat WhatsApp'),
        style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail sparing')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_s == null || _sesi == null)
              ? const EmptyState(
                  icon: Icons.search_off, pesan: 'Postingan tidak ditemukan')
              : _isi(),
    );
  }

  Widget _isi() {
    final s = _s!;
    final saya = _sesi!.id;
    final admin = _sesi!.role == Role.admin;
    final pemilik = s.idUserA == saya;
    final penantang = s.idUserB == saya;
    final lihatKontakA = !pemilik && s.aktif;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        _kotak([
          Row(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.a(AppColors.lantaiGelap, .5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.garis, width: 1.5),
              ),
              child: Icon(ikonJenis(s.namaJenis),
                  color: AppColors.aksen, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.namaTimA, style: AppText.bagian),
                  const SizedBox(height: 4),
                  Text('Mencari lawan ${s.namaJenis ?? ''}',
                      style: const TextStyle(color: AppColors.redup)),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 14),
          SparingStatusChip(s.status),
        ]),
        _kotak([
          _baris(Icons.event, 'Waktu',
              '${fmtTanggalIndo(s.tanggal)} • ${fmtMenit(s.mulaiMenit)}'),
          _baris(
              Icons.place_outlined,
              'Lapangan',
              s.namaLapangan == null
                  ? 'Belum ditentukan'
                  : '${s.namaLapangan}${s.alamatLapangan == null ? '' : '\n${s.alamatLapangan}'}'),
          _baris(Icons.speed, 'Level', s.level),
          if (s.catatan.isNotEmpty)
            _baris(Icons.notes, 'Catatan', s.catatan),
          if (pemilik) _baris(Icons.phone_outlined, 'WhatsApp yang tampil di postingan', tampilWa(s.waA)),
        ]),

        if (s.status == StatusSparing.cocok && (pemilik || penantang))
          _kotak([
            const Row(children: [
              Icon(Icons.check_circle_outline, color: AppColors.aksen),
              SizedBox(width: 10),
              Expanded(
                child: Text('Sparing cocok! Hubungi tim lawan lewat WhatsApp untuk atur detailnya.',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.teks)),
              ),
            ]),
          ], garis: AppColors.aksen),

        if (lihatKontakA)
          _kontak('Kontak ${s.namaTimA}', s.namaTimA, s.waA),

        // Data penantang: hanya muncul untuk tim A, tim B sendiri, dan admin (diatur RLS).
        if (s.namaTimB != null && s.waB != null && (pemilik || admin))
          _kontak('Tim penantang', s.namaTimB!, s.waB!),

        if (s.status == StatusSparing.menunggu && pemilik) ...[
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _proses
                    ? null
                    : () async {
                        if (await _konfirmasi('Tolak tantangan?',
                            'Postingan akan terbuka lagi untuk tim lain.', 'Tolak')) {
                          _jalankan(() => DbHelper.instance.tolakTantangan(s.id),
                              'Tantangan ditolak. Postingan terbuka lagi.');
                        }
                      },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  foregroundColor: AppColors.galat,
                  side: const BorderSide(color: AppColors.galat, width: 1.5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Tolak'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _proses
                    ? null
                    : () => _jalankan(
                        () => DbHelper.instance.terimaSparing(s.id),
                        'Tantangan diterima. Silakan hubungi lawan lewat WhatsApp.'),
                child: const Text('Terima'),
              ),
            ),
          ]),
          const SizedBox(height: 12),
        ],

        if (s.status == StatusSparing.terbuka && !pemilik && !admin)
          FilledButton.icon(
            onPressed: _proses ? null : _tantang,
            icon: const Icon(Icons.sports_kabaddi),
            label: const Text('Tantang tim ini'),
          ),

        if (s.status == StatusSparing.menunggu && penantang) ...[
          const Text('Tantanganmu sudah terkirim. Menunggu jawaban tim pembuat postingan.',
              style: AppText.redup),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _proses
                ? null
                : () async {
                    if (await _konfirmasi('Batalkan tantangan?',
                        'Tantanganmu akan ditarik kembali.', 'Batalkan')) {
                      _jalankan(() => DbHelper.instance.batalkanTantangan(s.id),
                          'Tantangan dibatalkan');
                    }
                  },
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              foregroundColor: AppColors.teks,
              side: const BorderSide(color: AppColors.garis, width: 1.5),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Batalkan tantangan'),
          ),
        ],

        if (s.status == StatusSparing.cocok && pemilik && s.idLapangan != null) ...[
          FilledButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/lapangan-detail',
                arguments: s.idLapangan),
            icon: const Icon(Icons.event_available),
            label: const Text('Lanjut booking lapangan'),
          ),
          const SizedBox(height: 12),
        ],

        if (pemilik && s.aktif)
          TextButton(
            onPressed: _proses
                ? null
                : () async {
                    if (await _konfirmasi('Batalkan postingan?',
                        'Postingan sparing ini akan ditutup.', 'Batalkan postingan')) {
                      _jalankan(() => DbHelper.instance.batalSparing(s.id),
                          'Postingan dibatalkan');
                    }
                  },
            style: TextButton.styleFrom(foregroundColor: AppColors.galat),
            child: const Text('Batalkan postingan'),
          ),

        if (admin)
          TextButton.icon(
            onPressed: _proses
                ? null
                : () async {
                    if (!await _konfirmasi('Hapus postingan?',
                        'Postingan dihapus permanen (moderasi admin).', 'Hapus')) {
                      return;
                    }
                    final err = await DbHelper.instance.hapusSparing(s.id);
                    if (!mounted) return;
                    if (err != null) {
                      _info(err, JenisNotif.gagal);
                    } else {
                      _info('Postingan dihapus');
                      Navigator.pop(context);
                    }
                  },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Hapus postingan (admin)'),
            style: TextButton.styleFrom(foregroundColor: AppColors.galat),
          ),
      ],
    );
  }
}
