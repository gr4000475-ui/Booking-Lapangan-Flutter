// Layar pembuka: mengecek sesi login, lalu mengarahkan ke halaman Login atau halaman utama.

import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/session_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _cekSesi();
  }

  // T4: jika sesi tersimpan, langsung ke beranda
  Future<void> _cekSesi() async {
    final sesi = await SessionService.baca();
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    AuthService.splashSelesai = true;
    // Dibuka dari link reset password (web): login -> form password baru.
    if (AuthService.modePemulihan) {
      Navigator.pushReplacementNamed(context, '/login');
      Navigator.pushNamed(context, '/lupa-password', arguments: true);
      return;
    }
    Navigator.pushReplacementNamed(context, sesi == null ? '/login' : '/home');
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sports_soccer, size: 80, color: Colors.green),
            SizedBox(height: 12),
            Text('Booking Lapangan',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            SizedBox(height: 24),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
