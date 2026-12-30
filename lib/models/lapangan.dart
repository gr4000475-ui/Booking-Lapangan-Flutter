// Model Lapangan: data satu lapangan (nama, alamat, harga per jam, lokasi, link Instagram).

class Lapangan {
  final int? id;
  // Relasi ke tabel jenis_olahraga (misalnya futsal atau badminton).
  final int idJenis;
  final String? namaJenis; // hasil JOIN, tidak disimpan
  final String nama;
  final String alamat;
  final int hargaPerJam;
  // Koordinat lokasi lapangan, untuk ditampilkan di peta.
  final double latitude;
  final double longitude;
  final String deskripsi;
  final String instagram; // link Instagram untuk melihat foto lapangan, boleh kosong

  Lapangan({
    this.id,
    required this.idJenis,
    this.namaJenis,
    required this.nama,
    required this.alamat,
    required this.hargaPerJam,
    required this.latitude,
    required this.longitude,
    this.deskripsi = '',
    this.instagram = '',
  });

  // Format kolom database (snake_case). Dipakai saat insert atau update di db_helper.dart.
  Map<String, Object?> toMap() => {
        'id': id,
        'id_jenis': idJenis,
        'nama': nama,
        'alamat': alamat,
        'harga_per_jam': hargaPerJam,
        'latitude': latitude,
        'longitude': longitude,
        'deskripsi': deskripsi,
        'instagram': instagram,
      };

  // Membaca hasil query Supabase (Map) menjadi objek Lapangan. Latitude dan longitude diubah ke double.
  factory Lapangan.fromMap(Map<String, Object?> m) => Lapangan(
        id: m['id'] as int,
        idJenis: m['id_jenis'] as int,
        namaJenis: m['nama_jenis'] as String?,
        nama: m['nama'] as String,
        alamat: m['alamat'] as String,
        hargaPerJam: m['harga_per_jam'] as int,
        latitude: (m['latitude'] as num).toDouble(),
        longitude: (m['longitude'] as num).toDouble(),
        deskripsi: (m['deskripsi'] as String?) ?? '',
        instagram: (m['instagram'] as String?) ?? '',
      );
}
