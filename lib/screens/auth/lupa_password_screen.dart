// Alur lupa password 3 langkah: isi email, masukkan kode OTP, lalu buat password baru.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/court_lines.dart';
import '../../widgets/motion.dart';
import '../../utils/notif.dart';

/// Lupa password dalam 3 langkah: email -> kode OTP dari email -> password baru.
///
/// Argumen route `true` = dibuka dari link reset di email (web), langsung ke langkah 3.
class LupaPasswordScreen extends StatefulWidget {
  const LupaPasswordScreen({super.key});

  @override
  State<LupaPasswordScreen> createState() => _LupaPasswordScreenState();
}

class _LupaPasswordScreenState extends State<LupaPasswordScreen> {
  static const _jedaKirimUlang = 60; // detik

  final _formEmail = GlobalKey<FormState>();
  final _formKode = GlobalKey<FormState>();
  final _formPass = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _kode = TextEditingController();
  final _pass = TextEditingController();
  final _konfirmasi = TextEditingController();

  int _langkah = 0; // 0 email, 1 kode, 2 password baru
  bool _loading = false;
  bool _sembunyi = true;
  bool _selesai = false;
  bool _argDibaca = false;
  int _hitungMundur = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    AuthService.layarResetAktif = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argDibaca) return;
    _argDibaca = true;
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg == true || AuthService.modePemulihan) _langkah = 2;
  }

  @override
  void dispose() {
    _timer?.cancel();
    // Pengguna keluar di tengah jalan setelah kode valid: tutup sesi pemulihan.
    if (_langkah == 2 && !_selesai) AuthService.logout();
    AuthService.modePemulihan = false;
    AuthService.layarResetAktif = false;
    _email.dispose();
    _kode.dispose();
    _pass.dispose();
    _konfirmasi.dispose();
    super.dispose();
  }

  void _pesan(String t, [JenisNotif jenis = JenisNotif.sukses]) => tampilNotif(context, t, jenis);

  void _mulaiHitungMundur() {
    _timer?.cancel();
    setState(() => _hitungMundur = _jedaKirimUlang);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _hitungMundur--);
      if (_hitungMundur <= 0) t.cancel();
    });
  }

  Future<void> _kirimKode() async {
    if (_langkah == 0 && !_formEmail.currentState!.validate()) return;
    setState(() => _loading = true);
    final err = await AuthService.kirimKodeReset(_email.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null) {
      _pesan(err, JenisNotif.gagal);
      return;
    }
    _mulaiHitungMundur();
    setState(() => _langkah = 1);
    _pesan('Jika email terdaftar, kode reset sudah dikirim. Cek juga folder Spam.');
  }

  Future<void> _verifikasi() async {
    if (!_formKode.currentState!.validate()) return;
    setState(() => _loading = true);
    final err = await AuthService.verifikasiKodeReset(_email.text, _kode.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null) {
      _pesan(err, JenisNotif.gagal);
      return;
    }
    setState(() => _langkah = 2);
  }

  Future<void> _simpan() async {
    if (!_formPass.currentState!.validate()) return;
    setState(() => _loading = true);
    final err = await AuthService.simpanPasswordBaru(_pass.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null) {
      _pesan(err, JenisNotif.gagal);
      return;
    }
    _selesai = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.kartu,
        icon: const Icon(Icons.verified_user, color: AppColors.aksen, size: 48),
        title: const Text('Password berhasil diganti'),
        content: const Text('Silakan masuk memakai password baru Anda.'),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(c), child: const Text('Ke halaman masuk')),
        ],
      ),
    );
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  // ---------- UI ----------
  Widget _tombol(String teks, VoidCallback aksi) => SizedBox(
        width: double.infinity,
        height: 52,
        child: FilledButton(
          onPressed: _loading ? null : aksi,
          child: _loading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: AppColors.tinta))
              : Text(teks),
        ),
      );

  Widget _indikator() {
    const label = ['Email', 'Kode', 'Password baru'];
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= _langkah ? AppColors.aksen : AppColors.garis,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 6),
                Text(label[i],
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: i <= _langkah ? AppColors.teks : AppColors.redup)),
              ],
            ),
          ),
          if (i < 2) const SizedBox(width: 8),
        ],
      ],
    );
  }

  Widget _langkahEmail() => Form(
        key: _formEmail,
        child: Column(children: [
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _loading ? null : _kirimKode(),
            decoration: fieldDeco('Email terdaftar', Icons.email_outlined),
            validator: Validators.email,
          ),
          const SizedBox(height: 22),
          _tombol('Kirim kode reset', _kirimKode),
        ]),
      );

  Widget _langkahKode() => Form(
        key: _formKode,
        child: Column(children: [
          Text.rich(
            TextSpan(style: AppText.redup, children: [
              const TextSpan(text: 'Masukkan kode yang dikirim ke '),
              TextSpan(
                  text: _email.text.trim(),
                  style: const TextStyle(
                      color: AppColors.teks, fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _kode,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
                fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 10),
            onFieldSubmitted: (_) => _loading ? null : _verifikasi(),
            decoration: fieldDeco('Kode OTP', Icons.pin_outlined)
                .copyWith(counterText: ''),
            validator: (v) => (v == null || v.trim().length < 6)
                ? 'Kode minimal 6 digit'
                : null,
          ),
          const SizedBox(height: 22),
          _tombol('Verifikasi kode', _verifikasi),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: _loading ? null : () => setState(() => _langkah = 0),
                child: const Text('Ganti email'),
              ),
              TextButton(
                onPressed: (_loading || _hitungMundur > 0) ? null : _kirimKode,
                child: Text(_hitungMundur > 0
                    ? 'Kirim ulang (${_hitungMundur}s)'
                    : 'Kirim ulang kode'),
              ),
            ],
          ),
        ]),
      );

  Widget _langkahPassword() {
    final mata = IconButton(
      icon: Icon(_sembunyi
          ? Icons.visibility_outlined
          : Icons.visibility_off_outlined),
      onPressed: () => setState(() => _sembunyi = !_sembunyi),
    );
    return Form(
      key: _formPass,
      child: Column(children: [
        TextFormField(
          controller: _pass,
          obscureText: _sembunyi,
          textInputAction: TextInputAction.next,
          decoration: fieldDeco('Password baru', Icons.lock_outline, suffix: mata),
          validator: Validators.password,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _konfirmasi,
          obscureText: _sembunyi,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _loading ? null : _simpan(),
          decoration: fieldDeco('Ulangi password baru', Icons.lock_reset),
          validator: (v) =>
              v != _pass.text ? 'Konfirmasi password tidak sama' : null,
        ),
        const SizedBox(height: 22),
        _tombol('Simpan password baru', _simpan),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (judul, sub) = switch (_langkah) {
      0 => ('Lupa password?', 'Masukkan email akunmu. Kami kirim kode untuk membuat password baru.'),
      1 => ('Cek email kamu', 'Kode berlaku sebentar. Jangan bagikan kode ke siapa pun.'),
      _ => ('Buat password baru', 'Gunakan minimal 6 karakter yang mudah kamu ingat.'),
    };

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(),
      body: CourtBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.aksen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                          [Icons.lock_reset, Icons.mark_email_read_outlined, Icons.key][_langkah],
                          size: 30,
                          color: AppColors.tinta),
                    ).masuk(0),
                    const SizedBox(height: 24),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Column(
                        key: ValueKey(_langkah),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(judul, style: AppText.hero),
                          const SizedBox(height: 10),
                          Text(sub, style: AppText.redup),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _indikator(),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.a(AppColors.lantaiGelap, .7),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.garis, width: 1.5),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: KeyedSubtree(
                          key: ValueKey(_langkah),
                          child: switch (_langkah) {
                            0 => _langkahEmail(),
                            1 => _langkahKode(),
                            _ => _langkahPassword(),
                          },
                        ),
                      ),
                    ).masuk(2),
                    if (_langkah == 0)
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Ingat password? Masuk'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
