// Layanan autentikasi: daftar, login, logout, dan lupa password. Memakai Supabase Auth.

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import '../database/db_helper.dart';
import '../models/user.dart';
import 'session_service.dart';

/// Autentikasi memakai Supabase Auth. Password di-hash dan disimpan oleh Supabase,
/// bukan lagi di tabel milik aplikasi.
class AuthService {
  // Jalan pintas ke modul autentikasi milik Supabase.
  static GoTrueClient get _auth => Supabase.instance.client.auth;

  /// Mengembalikan pesan error, atau null jika berhasil.
  /// Register SELALU membuat role 'user' (ditetapkan trigger di database).
  /// Admin diangkat lewat SQL, lihat supabase/schema.sql langkah 6.
  // Mendaftarkan akun baru di Supabase Auth. Trigger database otomatis membuat profil dengan role user.
  static Future<String?> register(String nama, String email, String password) async {
    try {
      final res = await _auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
        data: {'nama': nama.trim()},
      );
      // Jika "Confirm email" aktif, email yang sudah ada tidak melempar error
      // melainkan mengembalikan user tanpa identitas.
      if (res.user != null && (res.user!.identities?.isEmpty ?? false)) {
        return 'Email sudah terdaftar';
      }
      // Alur aplikasi: setelah daftar kembali ke halaman Login.
      await _auth.signOut();
      return null;
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('already')) return 'Email sudah terdaftar';
      return e.message;
    } catch (_) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
    }
  }

  // Login: cek email dan password, lalu ambil profil dari tabel users. Jika profil tidak ada, login dibatalkan.
  static Future<User?> login(String email, String password) async {
    try {
      await _auth.signInWithPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final u = await DbHelper.instance.getProfilSaya();
      if (u == null) {
        await _auth.signOut();
        return null;
      }
      await SessionService.simpan(u);
      return u;
    } catch (_) {
      return null;
    }
  }

  // ---------- LUPA PASSWORD ----------
  // Alur utama memakai KODE OTP dari email (jalan di Android, iOS, web tanpa deep link):
  //   1. kirimKodeReset(email)       -> Supabase mengirim email berisi kode
  //   2. verifikasiKodeReset(...)    -> kode benar = sesi pemulihan aktif
  //   3. simpanPasswordBaru(...)     -> password diganti, lalu logout
  // Di web, link pada email juga didukung: aplikasi menangkap event
  // passwordRecovery dan langsung membuka langkah 3 (lihat main.dart).

  /// true jika aplikasi dibuka dari link reset password (web).
  static bool modePemulihan = false;

  /// Diisi SplashScreen; sebelum true, navigasi pemulihan diserahkan ke splash.
  static bool splashSelesai = false;

  /// true selama LupaPasswordScreen terbuka (mencegah halaman dibuka dua kali).
  static bool layarResetAktif = false;

  // Menerjemahkan pesan error Supabase (bahasa Inggris) menjadi pesan Indonesia yang mudah dipahami.
  static String _pesanAuth(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('rate limit') || m.contains('security purposes')) {
      return 'Terlalu sering meminta kode. Tunggu sebentar lalu coba lagi.';
    }
    if (m.contains('expired') || m.contains('invalid')) {
      return 'Kode salah atau sudah kedaluwarsa.';
    }
    if (m.contains('different from the old')) {
      return 'Password baru harus berbeda dari password lama.';
    }
    if (m.contains('weak') || m.contains('at least')) {
      return 'Password terlalu lemah. Gunakan minimal 6 karakter.';
    }
    return e.message;
  }

  static const _gagalKoneksi =
      'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';

  /// Meminta Supabase mengirim email reset. Demi keamanan, Supabase tidak
  /// memberi tahu apakah email terdaftar, jadi pesan sukses dibuat netral.
  // Langkah 1 lupa password: meminta kode OTP dikirim ke email.
  static Future<String?> kirimKodeReset(String email) async {
    try {
      await _auth.resetPasswordForEmail(
        email.trim().toLowerCase(),
        // Untuk link di email (web). Harus terdaftar di Supabase > Auth > URL Configuration.
        redirectTo: kIsWeb ? '${Uri.base.origin}${Uri.base.path}' : null,
      );
      return null;
    } on AuthException catch (e) {
      return _pesanAuth(e);
    } catch (_) {
      return _gagalKoneksi;
    }
  }

  // Langkah 2: mencocokkan kode OTP. Jika benar, Supabase membuat sesi pemulihan sementara.
  static Future<String?> verifikasiKodeReset(String email, String kode) async {
    try {
      final res = await _auth.verifyOTP(
        type: OtpType.recovery,
        email: email.trim().toLowerCase(),
        token: kode.trim(),
      );
      return res.session == null ? 'Kode salah atau sudah kedaluwarsa.' : null;
    } on AuthException catch (e) {
      return _pesanAuth(e);
    } catch (_) {
      return _gagalKoneksi;
    }
  }

  /// Butuh sesi pemulihan (hasil langkah 2 atau link email).
  /// Setelah berhasil, sesi ditutup agar pengguna login ulang dengan password baru.
  static Future<String?> simpanPasswordBaru(String password) async {
    if (_auth.currentSession == null) {
      return 'Sesi pemulihan berakhir. Ulangi dari awal.';
    }
    try {
      // Langkah 3: mengganti password lewat sesi pemulihan.
      await _auth.updateUser(UserAttributes(password: password));
      modePemulihan = false;
      await logout();
      return null;
    } on AuthException catch (e) {
      return _pesanAuth(e);
    } catch (_) {
      return _gagalKoneksi;
    }
  }

  // Logout dari Supabase, lalu menghapus sesi lokal.
  static Future<void> logout() async {
    try {
      await _auth.signOut();
    } catch (_) {}
    await SessionService.hapus();
  }
}
