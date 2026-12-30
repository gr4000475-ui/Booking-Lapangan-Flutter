// Alamat dan kunci publik untuk terhubung ke database online Supabase. Dibaca di main.dart saat aplikasi dibuka.

/// Isi dua nilai ini dari Supabase Dashboard > Project Settings > API.
///
/// - url     : "Project URL"
/// - anonKey : "anon public" key (aman ditaruh di aplikasi karena akses dijaga RLS)
///
/// JANGAN PERNAH memakai "service_role" key di aplikasi. Key itu melewati semua proteksi.
class SupabaseConfig {
  // Alamat server database online (Supabase) milik proyek ini.
  static const String url =
      'https://zruemmywfovmzcyjizrc.supabase.co';

  // Kunci publik (anon). Aman ditaruh di aplikasi karena akses data dijaga RLS di database.
  static const String anonKey =
      'sb_publishable_kbyajl9GFBeOFuqam3-VAQ_BE1EamPD';

  // Penanda bahwa konfigurasi sudah diisi. main.dart mengecek ini sebelum menyambung.
  static const bool sudahDiisi = true;
}