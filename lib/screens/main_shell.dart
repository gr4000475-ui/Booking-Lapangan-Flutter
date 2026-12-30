// Kerangka halaman utama setelah login, berisi navigasi antar tab.

import 'package:flutter/material.dart';
import '../services/session_service.dart';
import '../utils/constants.dart';
import 'lapangan/lapangan_list_screen.dart';
import 'sparing/sparing_list_screen.dart';
import 'booking/riwayat_screen.dart';
import 'admin/dashboard_screen.dart';
import 'profil_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  Sesi? _sesi;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    SessionService.baca().then((s) {
      if (mounted) setState(() => _sesi = s);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_sesi == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final admin = _sesi!.role == Role.admin;

    final pages = <Widget>[
      const LapanganListScreen(),
      const SparingListScreen(),
      const RiwayatScreen(),
      if (admin) const DashboardScreen(),
      const ProfilScreen(),
    ];
    final tujuan = <NavigationDestination>[
      const NavigationDestination(icon: Icon(Icons.sports_soccer), label: 'Lapangan'),
      const NavigationDestination(icon: Icon(Icons.groups), label: 'Sparing'),
      const NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
      if (admin)
        const NavigationDestination(icon: Icon(Icons.dashboard), label: 'Ringkasan'),
      const NavigationDestination(icon: Icon(Icons.person), label: 'Profil'),
    ];

    return Scaffold(
      // Halaman dibangun ulang saat tab dipilih, sehingga data selalu segar
      // Perpindahan tab memudar halus
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOut,
        child: KeyedSubtree(key: ValueKey(_index), child: pages[_index]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: tujuan,
      ),
    );
  }
}
