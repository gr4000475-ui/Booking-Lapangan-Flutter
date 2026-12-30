// Model User: profil pengguna (penyewa atau admin).

class User {
  final int? id;
  final String nama;
  final String email;
  // Password tidak lagi disimpan di tabel ini, karena sudah dikelola Supabase Auth.
  final String password;
  final String role;

  User({
    this.id,
    required this.nama,
    required this.email,
    required this.password,
    required this.role,
  });

  // Mengubah objek menjadi Map (format kolom database) untuk disimpan atau dikirim.
  Map<String, Object?> toMap() => {
        'id': id,
        'nama': nama,
        'email': email,
        'password': password,
        'role': role,
      };

  // Membuat objek User dari hasil baca database.
  factory User.fromMap(Map<String, Object?> m) => User(
        id: m['id'] as int,
        nama: m['nama'] as String,
        email: m['email'] as String,
        password: m['password'] as String,
        role: m['role'] as String,
      );
}
