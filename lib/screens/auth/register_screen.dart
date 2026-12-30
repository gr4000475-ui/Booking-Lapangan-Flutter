// Form daftar akun penyewa baru.

import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/court_lines.dart';
import '../../widgets/motion.dart';
import '../../widgets/scroll_word_reveal.dart';
import '../../utils/notif.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _konfirmasi = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _pass.dispose();
    _konfirmasi.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    tampilNotif(context, 'Mendaftarkan akun...', JenisNotif.proses);
    final error = await AuthService.register(_nama.text, _email.text, _pass.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      tampilNotif(context, error, JenisNotif.gagal);
      return;
    }
    tampilNotif(context, 'Registrasi berhasil, silakan masuk', JenisNotif.sukses);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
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
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ScrollWordReveal('Buat akun penyewa',
                          style: AppText.hero),
                      const SizedBox(height: 10),
                      const Text('Cukup satu akun untuk memesan semua lapangan.',
                              style: AppText.redup)
                          .masuk(3),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.a(AppColors.lantaiGelap, .7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.garis, width: 1.5),
                        ),
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _nama,
                              textInputAction: TextInputAction.next,
                              decoration:
                                  fieldDeco('Nama lengkap', Icons.person_outline),
                              validator: Validators.nama,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: fieldDeco('Email', Icons.email_outlined),
                              validator: Validators.email,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _pass,
                              obscureText: true,
                              textInputAction: TextInputAction.next,
                              decoration:
                                  fieldDeco('Password', Icons.lock_outline),
                              validator: Validators.password,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _konfirmasi,
                              obscureText: true,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _loading ? null : _daftar(),
                              decoration: fieldDeco(
                                  'Konfirmasi password', Icons.lock_reset),
                              validator: (v) => v != _pass.text
                                  ? 'Konfirmasi password tidak sama'
                                  : null,
                            ),
                            const SizedBox(height: 22),
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: FilledButton(
                                onPressed: _loading ? null : _daftar,
                                child: _loading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: AppColors.tinta))
                                    : const Text('Buat akun'),
                              ),
                            ),
                          ],
                        ),
                      ).masuk(4),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
