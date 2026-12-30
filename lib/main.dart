// Titik masuk aplikasi (entry point). Menyiapkan Supabase, mengecek koneksi, lalu mendaftarkan semua rute halaman.

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthChangeEvent, Supabase;
import 'config/supabase_config.dart';
import 'services/auth_service.dart';
import 'screens/auth/lupa_password_screen.dart';
import 'screens/booking/patungan_screen.dart';
import 'screens/sparing/sparing_detail_screen.dart';
import 'screens/sparing/sparing_form_screen.dart';
import 'database/db_helper.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/main_shell.dart';
import 'screens/lapangan/lapangan_detail_screen.dart';
import 'screens/lapangan/lapangan_form_screen.dart';
import 'screens/booking/booking_form_screen.dart';
import 'screens/booking/pembayaran_screen.dart';
import 'screens/admin/pengaturan_screen.dart';
import 'screens/admin/dashboard_screen.dart';
import 'screens/lapangan/galeri_screen.dart';

// Fungsi utama yang dijalankan pertama kali.
// Urutan: siapkan Flutter, sambungkan ke Supabase, cek koneksi, lalu jalankan aplikasi.
// Jika ada langkah yang gagal, tampilkan StartupErrorApp (layar error).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Database online (Supabase). Data tersimpan di server, bukan di perangkat.
  try {
    if (!SupabaseConfig.sudahDiisi) {
      throw 'URL dan anon key Supabase belum diisi di lib/config/supabase_config.dart';
    }
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
    );
    await DbHelper.instance.periksaKoneksi();
    _dengarkanPemulihanPassword();
    runApp(const BookingLapanganApp());
  } catch (e, st) {
    debugPrint('Gagal menyiapkan database: $e\n$st');
    runApp(StartupErrorApp(error: e.toString()));
  }
}

/// Navigator global, dipakai untuk membuka halaman dari luar widget tree.
// Kunci navigasi global, dipakai untuk pindah halaman dari luar widget (misalnya saat link reset password dibuka).
final navigatorKey = GlobalKey<NavigatorState>();

/// Web: saat pengguna mengklik link reset password di email, Supabase memicu
/// event passwordRecovery. Aplikasi langsung membuka form password baru.
void _dengarkanPemulihanPassword() {
  Supabase.instance.client.auth.onAuthStateChange.listen((data) {
    // Hanya proses event pemulihan password, event login/logout lain diabaikan.
    if (data.event != AuthChangeEvent.passwordRecovery) return;
    // verifyOTP di dalam halaman lupa password juga memicu event ini: abaikan.
    if (AuthService.layarResetAktif) return;
    if (AuthService.modePemulihan) return; // sudah ditangani
    // Tandai bahwa aplikasi sedang dalam mode pemulihan, supaya halaman tidak dibuka dua kali.
    AuthService.modePemulihan = true;
    // Jika splash masih tampil, splash yang akan mengarahkan (lihat splash_screen.dart).
    if (AuthService.splashSelesai) {
      navigatorKey.currentState?.pushNamed('/lupa-password', arguments: true);
    }
  });
}

// Widget akar aplikasi: mengatur tema, navigator global, dan daftar rute halaman.
class BookingLapanganApp extends StatelessWidget {
  const BookingLapanganApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Booking Lapangan',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.tema,
      // Halaman pertama yang dibuka adalah SplashScreen (cek sesi login).
      initialRoute: '/',
      // Daftar rute: nama halaman -> widget. Dipanggil dengan Navigator.pushNamed('/nama').
      routes: {
        '/': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/lupa-password': (context) => const LupaPasswordScreen(),
        '/home': (context) => const MainShell(),
        '/lapangan-detail': (context) => const LapanganDetailScreen(),
        '/lapangan-form': (context) => const LapanganFormScreen(),
        '/booking-form': (context) => const BookingFormScreen(),
        '/pembayaran': (context) => const PembayaranScreen(),
        '/pengaturan': (context) => const PengaturanScreen(),
        '/dashboard': (context) => const DashboardScreen(),
        '/galeri': (context) => const GaleriScreen(),
        '/patungan': (context) => const PatunganScreen(),
        '/sparing-form': (context) => const SparingFormScreen(),
        '/sparing-detail': (context) => const SparingDetailScreen(),
      },
    );
  }
}


// Layar yang tampil jika koneksi database gagal saat aplikasi dibuka.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.error});
  final String error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SelectableText(
              'Aplikasi gagal terhubung ke database online.\n\n$error\n\nPeriksa koneksi internet, isi lib/config/supabase_config.dart, dan pastikan supabase/schema.sql sudah dijalankan.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
