// Layar profil pengguna dan tombol logout.

import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/session_service.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  Sesi? _sesi;

  @override
  void initState() {
    super.initState();
    SessionService.baca().then((s) {
      if (mounted) setState(() => _sesi = s);
    });
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(radius: 40, child: Icon(Icons.person, size: 40)),
            const SizedBox(height: 12),
            Text(_sesi?.nama ?? '-',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text('Role: ${_sesi?.role ?? '-'}'),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
            ),
          ],
        ),
      ),
    );
  }
}
