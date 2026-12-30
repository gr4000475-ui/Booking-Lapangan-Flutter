// Form tambah atau ubah lapangan (admin), termasuk mengambil lokasi GPS.

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../database/db_helper.dart';
import '../../models/lapangan.dart';
import '../../utils/validators.dart';
import '../../utils/instagram.dart';
import '../../utils/notif.dart';

class LapanganFormScreen extends StatefulWidget {
  const LapanganFormScreen({super.key});

  @override
  State<LapanganFormScreen> createState() => _LapanganFormScreenState();
}

class _LapanganFormScreenState extends State<LapanganFormScreen> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _alamat = TextEditingController();
  final _harga = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _deskripsi = TextEditingController();
  final _ig = TextEditingController();

  List<Map<String, Object?>> _jenis = [];
  int? _idJenis;
  Lapangan? _edit;
  bool _diinisialisasi = false;
  bool _simpan = false;

  // Mengecek apakah form dibuka untuk tambah data atau mengedit lapangan yang ada.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_diinisialisasi) return;
    _diinisialisasi = true;
    // Jika ada objek Lapangan dari route, berarti mode edit; jika null berarti tambah.
    _edit = ModalRoute.of(context)?.settings.arguments as Lapangan?;
    final e = _edit;
    if (e != null) {
      _nama.text = e.nama;
      _alamat.text = e.alamat;
      _harga.text = e.hargaPerJam.toString();
      _lat.text = e.latitude.toString();
      _lng.text = e.longitude.toString();
      _deskripsi.text = e.deskripsi;
      _ig.text = e.instagram;
      _idJenis = e.idJenis;
    }
    DbHelper.instance.getJenis().then((j) {
      if (mounted) setState(() => _jenis = j);
    });
  }

  @override
  // Melepaskan semua controller ketika halaman form ditutup.
  void dispose() {
    _nama.dispose();
    _alamat.dispose();
    _harga.dispose();
    _lat.dispose();
    _lng.dispose();
    _deskripsi.dispose();
    _ig.dispose();
    super.dispose();
  }

  void _pesan(String t, [JenisNotif jenis = JenisNotif.sukses]) => tampilNotif(context, t, jenis);

  // F6: ambil koordinat GPS pengguna
  // Mengambil koordinat GPS setelah memeriksa layanan lokasi dan izin pengguna.
  Future<void> _ambilLokasi() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _pesan('Aktifkan layanan lokasi/GPS terlebih dahulu', JenisNotif.gagal);
        return;
      }
      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission();
      }
      if (izin == LocationPermission.denied ||
          izin == LocationPermission.deniedForever) {
        _pesan('Izin lokasi ditolak', JenisNotif.gagal);
        return;
      }
      // Ambil posisi terkini; latitude dan longitude akan dimasukkan ke form.
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _lat.text = pos.latitude.toStringAsFixed(6);
        _lng.text = pos.longitude.toStringAsFixed(6);
      });
    } catch (_) {
      if (!mounted) return;
      _pesan('Gagal mengambil lokasi. Pastikan izin lokasi diaktifkan (HTTPS).', JenisNotif.gagal);
    }
  }

  // Validasi semua input lalu susun objek Lapangan untuk disimpan.
  Future<void> _simpanData() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _simpan = true);
    tampilNotif(context, 'Menyimpan lapangan...', JenisNotif.proses);
    // Mengubah nilai dari kolom input menjadi objek model Lapangan.
    final l = Lapangan(
      id: _edit?.id,
      idJenis: _idJenis!,
      nama: _nama.text.trim(),
      alamat: _alamat.text.trim(),
      hargaPerJam: int.parse(_harga.text.trim()),
      latitude: double.parse(_lat.text.trim()),
      longitude: double.parse(_lng.text.trim()),
      deskripsi: _deskripsi.text.trim(),
      instagram: normalisasiIg(_ig.text) ?? '',
    );
    try {
      // Jika belum ada data lama, lakukan INSERT; jika ada, lakukan UPDATE.
      if (_edit == null) {
        await DbHelper.instance.insertLapangan(l);
      } else {
        await DbHelper.instance.updateLapangan(l);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _simpan = false);
      tampilNotif(context, DbHelper.pesanError(e), JenisNotif.gagal);
      return;
    }
    if (!mounted) return;
    tampilNotif(context,
        _edit == null ? 'Lapangan ditambahkan' : 'Lapangan diperbarui', JenisNotif.sukses);
    Navigator.pop(context, true);
  }

  // Menampilkan form input nama, jenis, alamat, harga, koordinat, dan deskripsi.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_edit == null ? 'Tambah Lapangan' : 'Ubah Lapangan')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        // Form dan GlobalKey dipakai untuk menjalankan validasi seluruh field.
        child: Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _nama,
                decoration: const InputDecoration(
                    labelText: 'Nama lapangan', border: OutlineInputBorder()),
                validator: (v) => Validators.wajib(v, 'Nama lapangan'),
              ),
              const SizedBox(height: 12),
              // Dropdown untuk memilih kategori/jenis olahraga lapangan.
              DropdownButtonFormField<int>(
                value: _idJenis,
                decoration: const InputDecoration(
                    labelText: 'Jenis olahraga', border: OutlineInputBorder()),
                items: [
                  for (final j in _jenis)
                    DropdownMenuItem(
                        value: j['id'] as int, child: Text(j['nama'] as String)),
                ],
                onChanged: (v) => setState(() => _idJenis = v),
                validator: (v) => v == null ? 'Pilih jenis olahraga' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _alamat,
                decoration: const InputDecoration(
                    labelText: 'Alamat', border: OutlineInputBorder()),
                validator: (v) => Validators.wajib(v, 'Alamat'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _harga,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Harga per jam (Rp)', border: OutlineInputBorder()),
                validator: (v) => Validators.angkaPositif(v, 'Harga'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _lat,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true, signed: true),
                      decoration: const InputDecoration(
                          labelText: 'Latitude', border: OutlineInputBorder()),
                      validator: (v) {
                        final e = Validators.desimal(v, 'Latitude');
                        if (e != null) return e;
                        final n = double.parse(v!.trim());
                        return (n < -90 || n > 90) ? 'Rentang -90 s/d 90' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _lng,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true, signed: true),
                      decoration: const InputDecoration(
                          labelText: 'Longitude', border: OutlineInputBorder()),
                      validator: (v) {
                        final e = Validators.desimal(v, 'Longitude');
                        if (e != null) return e;
                        final n = double.parse(v!.trim());
                        return (n < -180 || n > 180) ? 'Rentang -180 s/d 180' : null;
                      },
                    ),
                  ),
                ],
              ),
              // Tombol ini mengisi latitude dan longitude dari GPS perangkat.
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _ambilLokasi,
                  icon: const Icon(Icons.my_location),
                  label: const Text('Gunakan lokasi saya sekarang'),
                ),
              ),
              TextFormField(
                controller: _ig,
                keyboardType: TextInputType.url,
                validator: validasiIg,
                decoration: const InputDecoration(
                    labelText: 'Link Instagram (foto lapangan, opsional)',
                    hintText: 'https://www.instagram.com/akun',
                    border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deskripsi,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Deskripsi (opsional)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                // Tombol simpan dinonaktifkan selama proses penyimpanan berlangsung.
                child: FilledButton(
                  onPressed: _simpan ? null : _simpanData,
                  child: const Text('Simpan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
