// Pembuatan QRIS dinamis. Membaca teks QRIS statis toko, lalu menyisipkan nominal dan menghitung ulang checksum (CRC) sesuai format EMV QR.

import 'dart:convert';

/// Mengubah QRIS statis milik pengelola menjadi QRIS dinamis yang sudah berisi nominal,
/// sehingga penyewa tinggal scan dan nominalnya terisi otomatis.
///
/// Aturan (EMVCo / QRIS): tag 01 diubah dari "11" (statis) ke "12" (dinamis),
/// tag 54 (nominal) disisipkan sebelum tag 58, lalu CRC16-CCITT (tag 63) dihitung ulang.
class Qris {
  Qris._();

  static String crc16(String s) {
    var crc = 0xFFFF;
    for (final b in utf8.encode(s)) {
      crc ^= b << 8;
      for (var i = 0; i < 8; i++) {
        crc = (crc & 0x8000) != 0
            ? ((crc << 1) ^ 0x1021) & 0xFFFF
            : (crc << 1) & 0xFFFF;
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  static List<MapEntry<String, String>>? parse(String s) {
    final out = <MapEntry<String, String>>[];
    var i = 0;
    while (i < s.length) {
      if (i + 4 > s.length) return null;
      final tag = s.substring(i, i + 2);
      final len = int.tryParse(s.substring(i + 2, i + 4));
      if (len == null || i + 4 + len > s.length) return null;
      out.add(MapEntry(tag, s.substring(i + 4, i + 4 + len)));
      i += 4 + len;
    }
    return out;
  }

  static String _f(String tag, String v) =>
      '$tag${v.length.toString().padLeft(2, '0')}$v';

  /// Cek format dasar + CRC payload (dipakai saat admin menyimpan QRIS).
  static bool valid(String payload) {
    final p = payload.trim();
    if (p.length < 12 || !p.startsWith('000201')) return false;
    final tlv = parse(p);
    if (tlv == null || tlv.isEmpty || tlv.last.key != '63') return false;
    final tanpaCrc = p.substring(0, p.length - 4);
    return crc16(tanpaCrc) == p.substring(p.length - 4).toUpperCase();
  }

  /// Mengembalikan payload QRIS dinamis, atau null jika payload tidak valid.
  static String? dinamis(String payloadStatis, int nominal) {
    final p = payloadStatis.trim();
    if (nominal <= 0 || !valid(p)) return null;
    final tlv = parse(p)!;
    final b = StringBuffer();
    var disisipkan = false;
    for (final e in tlv) {
      if (e.key == '63' || e.key == '54') continue;
      if (!disisipkan && e.key.compareTo('54') > 0) {
        b.write(_f('54', nominal.toString()));
        disisipkan = true;
      }
      b.write(_f(e.key, e.key == '01' ? '12' : e.value));
    }
    if (!disisipkan) b.write(_f('54', nominal.toString()));
    b.write('6304');
    final body = b.toString();
    return body + crc16(body);
  }

  // ---------- QRIS BAWAAN (SIMULASI) ----------
  // Merchant, NMID, dan ID akun di bawah ini fiktif untuk keperluan simulasi.
  // Formatnya sah secara EMVCo (CRC benar), namun tidak terdaftar di jaringan
  // QRIS sehingga tidak memindahkan uang sungguhan.

  static const namaMerchantDemo = 'GOR KELOMPOK 4';
  static const nmidDemo = 'ID1024000000004';

  /// Tag 63 (CRC) + panjang 04; nilai CRC dihitung dari seluruh teks sebelumnya.
  static const _tagCrc = '6304';

  /// Payload QRIS statis bawaan. Dipakai bila admin belum mengatur QRIS sendiri.
  static final String demoStatis = () {
    final akun = _f('00', 'ID.CO.KELOMPOK4.WWW') +
        _f('01', '9360000000000000004') +
        _f('02', 'K4000000000004') +
        _f('03', 'UMI');
    final qris = _f('00', 'ID.CO.QRIS.WWW') + _f('02', nmidDemo) + _f('03', 'UMI');
    final body = _f('00', '01') +
        _f('01', '11') +
        _f('26', akun) +
        _f('51', qris) +
        _f('52', '7941') + // MCC 7941: lapangan / klub olahraga
        _f('53', '360') + // IDR
        _f('58', 'ID') +
        _f('59', namaMerchantDemo) +
        _f('60', 'JAKARTA') +
        _f('61', '10110') +
        _f('62', _f('07', 'A01')) +
        _tagCrc;
    return body + crc16(body);
  }();

  /// Payload yang dipakai: QRIS milik admin jika valid, selain itu QRIS demo.
  static String pakaiAtauDemo(String payloadAdmin) =>
      valid(payloadAdmin) ? payloadAdmin.trim() : demoStatis;

  static bool isDemo(String payload) => payload.trim() == demoStatis;

  /// Nama merchant (tag 59), kota (tag 60), dan NMID (tag 51 sub 02) untuk ditampilkan.
  static ({String merchant, String kota, String nmid}) info(String payload) {
    final tlv = parse(payload.trim()) ?? const [];
    String ambil(String tag) =>
        tlv.where((e) => e.key == tag).map((e) => e.value).firstOrNull ?? '';
    var nmid = '';
    final t51 = parse(ambil('51'));
    if (t51 != null) {
      nmid = t51.where((e) => e.key == '02').map((e) => e.value).firstOrNull ?? '';
    }
    return (merchant: ambil('59'), kota: ambil('60'), nmid: nmid);
  }
}
