// Data info stadion dan foto contoh untuk halaman galeri.

/// Info stadion: foto lokal (assets/lapangan/) dan Instagram klub pemilik stadion.
/// Kunci = bagian nama lapangan dalam huruf kecil tanpa spasi, tanpa aksen.
/// Lapangan baru: simpan foto di assets/lapangan/ lalu tambahkan satu baris di sini.
class InfoStadion {
  final String foto;
  final String ig;
  const InfoStadion(this.foto, this.ig);
}

const _stadion = {
  'bernabeu': InfoStadion('assets/lapangan/bernabeu.jpg', 'https://www.instagram.com/realmadrid/'),
  'etihad': InfoStadion('assets/lapangan/etihad.jpg', 'https://www.instagram.com/mancity/'),
  'allianz': InfoStadion('assets/lapangan/allianz.jpg', 'https://www.instagram.com/fcbayern/'),
  'oldtrafford': InfoStadion('assets/lapangan/old_trafford.jpg', 'https://www.instagram.com/manchesterunited/'),
  'campnou': InfoStadion('assets/lapangan/camp_nou.jpg', 'https://www.instagram.com/fcbarcelona/'),
};

/// Info stadion untuk nama lapangan, atau null jika tidak dikenali.
InfoStadion? infoStadion(String nama) {
  final k = nama.toLowerCase().replaceAll('é', 'e').replaceAll(' ', '');
  for (final e in _stadion.entries) {
    if (k.contains(e.key)) return e.value;
  }
  return null;
}
