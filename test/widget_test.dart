// Contoh test widget bawaan Flutter untuk menguji tampilan.

import 'package:flutter_test/flutter_test.dart';
import 'package:booking_lapangan/utils/validators.dart';
import 'package:booking_lapangan/utils/constants.dart';
import 'package:booking_lapangan/utils/qris.dart';

String _statis() {
  String f(String t, String v) => '$t${v.length.toString().padLeft(2, '0')}$v';
  final body = StringBuffer()
    ..write(f('00', '01'))
    ..write(f('01', '11'))
    ..write(f('26', '0014ID.CO.QRIS.WWW0215ID1234567890123'))
    ..write(f('52', '5812'))
    ..write(f('53', '360'))
    ..write(f('58', 'ID'))
    ..write(f('59', 'GOR CONTOH'))
    ..write(f('60', 'BANDUNG'))
    ..write('6304');
  return body.toString() + Qris.crc16(body.toString());
}

void main() {
  test('Validator email menolak format salah dan menerima format benar', () {
    expect(Validators.email('abc'), isNotNull);
    expect(Validators.email('admin@lapangan.com'), isNull);
  });

  test('Validator password minimal 6 karakter', () {
    expect(Validators.password('12345'), isNotNull);
    expect(Validators.password('123456'), isNull);
  });

  group('Jam operasional 08:00 - 01:00', () {
    test('format menit melewati tengah malam', () {
      expect(fmtMenit(Operasional.buka), '08:00');
      expect(fmtMenit(24 * 60), '00:00');
      expect(fmtMenit(Operasional.tutup), '01:00');
    });

    test('jam mulai terakhir 00:00 untuk 1 jam, dan 4 jam harus mulai 21:00', () {
      expect(jamMulaiValid(24 * 60, 1), isTrue); // 00:00-01:00
      expect(jamMulaiValid(24 * 60, 2), isFalse); // lewat jam tutup
      expect(jamMulaiValid(21 * 60, 4), isTrue); // 21:00-01:00
      expect(jamMulaiValid(7 * 60, 1), isFalse); // sebelum buka
      expect(jamMulaiValid(8 * 60 + 30, 1), isFalse); // bukan jam penuh
      expect(jamMulaiValid(10 * 60, Operasional.maksDurasiJam + 1), isFalse);
    });

    test('waktu setelah tengah malam jatuh ke hari berikutnya', () {
      final w = waktuDari('2026-11-25', 24 * 60 + 30);
      expect(w, DateTime(2026, 11, 26, 0, 30));
    });
  });

  group('Deteksi bentrok', () {
    test('rentang bersebelahan tidak bentrok', () {
      expect(bentrok(600, 660, 660, 720), isFalse);
      expect(bentrok(660, 720, 600, 660), isFalse);
    });
    test('rentang tumpang tindih bentrok (termasuk booking multi jam)', () {
      expect(bentrok(600, 780, 660, 720), isTrue); // 10-13 vs 11-12
      expect(bentrok(600, 660, 600, 660), isTrue);
      expect(bentrok(1380, 1500, 1440, 1500), isTrue); // 23:00-01:00 vs 00:00-01:00
    });
  });

  group('QRIS dinamis', () {
    test('CRC16 CCITT-FALSE sesuai vektor uji standar', () {
      expect(Qris.crc16('123456789'), '29B1');
    });

    test('payload statis valid dan diubah menjadi dinamis dengan nominal', () {
      final statis = _statis();
      expect(Qris.valid(statis), isTrue);

      final dinamis = Qris.dinamis(statis, 150000)!;
      expect(Qris.valid(dinamis), isTrue);
      final tlv = Qris.parse(dinamis)!;
      final peta = {for (final e in tlv) e.key: e.value};
      expect(peta['01'], '12');
      expect(peta['54'], '150000');
      // urutan tag tetap menaik, 54 berada sebelum 58
      final tag = tlv.map((e) => e.key).toList();
      expect(tag.indexOf('54') < tag.indexOf('58'), isTrue);
      expect([...tag]..sort(), tag);
    });

    test('payload rusak atau nominal nol ditolak', () {
      expect(Qris.valid('bukan qris'), isFalse);
      expect(Qris.dinamis('bukan qris', 1000), isNull);
      expect(Qris.dinamis(_statis(), 0), isNull);
      final rusak = _statis().replaceFirst('GOR', 'GOX');
      expect(Qris.valid(rusak), isFalse);
    });
  });

  group('QRIS demo (fiktif)', () {
    test('payload demo valid dan bisa dijadikan dinamis', () {
      expect(Qris.valid(Qris.demoStatis), isTrue);
      final d = Qris.dinamis(Qris.demoStatis, 75000)!;
      expect(Qris.valid(d), isTrue);
      final peta = {for (final e in Qris.parse(d)!) e.key: e.value};
      expect(peta['54'], '75000');
      expect(peta['01'], '12');
    });

    test('QRIS admin dipakai jika valid, selain itu jatuh ke demo', () {
      expect(Qris.pakaiAtauDemo(''), Qris.demoStatis);
      expect(Qris.pakaiAtauDemo('rusak'), Qris.demoStatis);
      expect(Qris.pakaiAtauDemo(_statis()), _statis());
      expect(Qris.isDemo(Qris.pakaiAtauDemo('')), isTrue);
    });

    test('info merchant dan NMID terbaca', () {
      final i = Qris.info(Qris.demoStatis);
      expect(i.merchant, Qris.namaMerchantDemo);
      expect(i.nmid, Qris.nmidDemo);
      expect(i.kota, 'JAKARTA');
    });
  });
}
