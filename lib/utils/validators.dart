// Aturan validasi input form (dipakai di TextFormField). Mengembalikan pesan error, atau null jika valid.

class Validators {
  // Kolom wajib tidak boleh kosong atau hanya berisi spasi.
  static String? wajib(String? v, [String label = 'Kolom']) =>
      (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null;

  static String? nama(String? v) {
    final e = wajib(v, 'Nama');
    if (e != null) return e;
    if (v!.trim().length < 3) return 'Nama minimal 3 karakter';
    return null;
  }

  // Cek format email dengan pola (regex) sederhana.
  static String? email(String? v) {
    final e = wajib(v, 'Email');
    if (e != null) return e;
    final ok = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(v!.trim());
    return ok ? null : 'Format email tidak valid';
  }

  // Password minimal 6 karakter.
  static String? password(String? v) {
    final e = wajib(v, 'Password');
    if (e != null) return e;
    return v!.length < 6 ? 'Password minimal 6 karakter' : null;
  }

  static String? angkaPositif(String? v, String label) {
    final e = wajib(v, label);
    if (e != null) return e;
    final n = int.tryParse(v!.trim());
    return (n == null || n <= 0) ? '$label harus berupa angka lebih dari 0' : null;
  }

  static String? desimal(String? v, String label) {
    final e = wajib(v, label);
    if (e != null) return e;
    return double.tryParse(v!.trim()) == null ? '$label harus berupa angka' : null;
  }
}
