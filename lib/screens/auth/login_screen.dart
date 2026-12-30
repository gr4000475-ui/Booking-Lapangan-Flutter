// Form login dengan email dan password.

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/court_lines.dart';
import '../../widgets/motion.dart';
import '../../widgets/scroll_word_reveal.dart';
import '../../utils/notif.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false;
  bool _sembunyi = true;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    tampilNotif(context, 'Sedang masuk...', JenisNotif.proses);
    final user = await AuthService.login(_email.text, _pass.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (user == null) {
      tampilNotif(context, 'Email atau password salah', JenisNotif.gagal);
      return;
    }
    tampilNotif(context, 'Berhasil masuk', JenisNotif.sukses);
    // pushReplacement: tombol kembali tidak lagi membuka Login
    Navigator.pushReplacementNamed(context, '/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.aksen,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.sports_soccer,
                            size: 30, color: AppColors.tinta),
                      )
                          .animate()
                          .scale(
                              begin: const Offset(.5, .5),
                              end: const Offset(1, 1),
                              duration: 600.ms,
                              curve: Curves.easeOutBack)
                          .fadeIn(duration: 300.ms),
                      const SizedBox(height: 28),
                      const ScrollWordReveal('Mau main di mana hari ini?',
                          style: AppText.hero),
                      const SizedBox(height: 10),
                      const Text(
                        'Masuk untuk melihat jadwal lapangan yang masih kosong.',
                        style: AppText.redup,
                      ).masuk(3),
                      const SizedBox(height: 28),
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
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: fieldDeco('Email', Icons.email_outlined),
                              validator: Validators.email,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _pass,
                              obscureText: _sembunyi,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _loading ? null : _login(),
                              decoration: fieldDeco(
                                'Password',
                                Icons.lock_outline,
                                suffix: IconButton(
                                  icon: Icon(_sembunyi
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined),
                                  onPressed: () =>
                                      setState(() => _sembunyi = !_sembunyi),
                                ),
                              ),
                              validator: Validators.password,
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => Navigator.pushNamed(
                                    context, '/lupa-password'),
                                child: const Text('Lupa password?'),
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: FilledButton(
                                onPressed: _loading ? null : _login,
                                child: _loading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: AppColors.tinta))
                                    : const Text('Masuk'),
                              ),
                            ),
                          ],
                        ),
                      ).masuk(4),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: () =>
                              Navigator.pushNamed(context, '/register'),
                          child: const Text('Belum punya akun? Daftar'),
                        ),
                      ).masuk(5),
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
