// Fungsi bantu nomor WhatsApp: normalisasi, validasi, format tampilan, dan membuka chat WhatsApp.

import 'package:url_launcher/url_launcher.dart';

/// Menormalkan nomor ke format 62xxxxxxxxxx. null jika tidak valid.
/// Aturannya sama dengan fungsi normalisasi_wa di supabase/schema.sql.
String? normalisasiWa(String raw) {
  var d = raw.replaceAll(RegExp(r'\D'), '');
  // Nomor diawali 08 diubah menjadi 628 (format internasional Indonesia).
  if (d.startsWith('0')) {
    d = '62${d.substring(1)}';
  } else if (d.startsWith('8')) {
    d = '62$d';
  }
  // Nomor Indonesia yang wajar panjangnya antara 10 sampai 15 digit.
  if (!d.startsWith('62') || d.length < 10 || d.length > 15) return null;
  return d;
}

String? validasiWa(String? v) {
  if (v == null || v.trim().isEmpty) return 'Nomor WhatsApp wajib diisi';
  if (normalisasiWa(v) == null) {
    return 'Nomor tidak valid, contoh: 081234567890';
  }
  return null;
}

/// 6281234567890 -> "+62 812-3456-7890"
// Mengubah nomor 62... menjadi tampilan rapi, misalnya +62 812-3456-7890.
String tampilWa(String nomor) {
  if (!nomor.startsWith('62')) return nomor;
  final r = nomor.substring(2);
  final b = StringBuffer('+62 ');
  for (var i = 0; i < r.length; i++) {
    if (i == 3 || i == 7) b.write('-');
    b.write(r[i]);
  }
  return b.toString();
}

/// Membuka chat WhatsApp (aplikasi atau web). false jika gagal dibuka.
Future<bool> bukaWhatsApp(String nomor, String pesan) async {
  // wa.me adalah link resmi WhatsApp: membuka chat ke nomor tertentu dengan teks yang sudah diisi.
  final uri = Uri.parse('https://wa.me/$nomor?text=${Uri.encodeComponent(pesan)}');
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// Membagikan teks lewat WhatsApp (pengguna memilih kontak tujuan sendiri).
Future<bool> bagikanWhatsApp(String pesan) async {
  // Tanpa nomor, pengguna memilih sendiri kontak tujuan.
  final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(pesan)}');
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
