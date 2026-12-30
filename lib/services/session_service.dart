// Menyimpan data sesi login (id, nama, role) di perangkat dengan SharedPreferences, agar tidak perlu login ulang.

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import '../models/user.dart';

// Data sesi ringan yang dipakai di seluruh aplikasi.
class Sesi {
  final int id;
  final String nama;
  final String role;
  Sesi(this.id, this.nama, this.role);
}

class SessionService {
  // Menyimpan data user yang baru login ke SharedPreferences.
  static Future<void> simpan(User u) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('sesi_id', u.id!);
    await p.setString('sesi_nama', u.nama);
    await p.setString('sesi_role', u.role);
  }

  // Membaca sesi. Jika token Supabase sudah habis, sesi lokal dihapus dan dianggap belum login.
  static Future<Sesi?> baca() async {
    final p = await SharedPreferences.getInstance();
    final id = p.getInt('sesi_id');
    if (id == null) return null;
    // Token Supabase habis/dicabut -> anggap belum login agar tidak error RLS.
    if (Supabase.instance.client.auth.currentSession == null) {
      await hapus();
      return null;
    }
    return Sesi(id, p.getString('sesi_nama') ?? '', p.getString('sesi_role') ?? '');
  }

  // Menghapus data sesi saat logout.
  static Future<void> hapus() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('sesi_id');
    await p.remove('sesi_nama');
    await p.remove('sesi_role');
  }
}
