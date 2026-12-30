// Fungsi bantu link Instagram: merapikan, memvalidasi, dan membuka link.

import 'package:url_launcher/url_launcher.dart';

/// Merapikan link Instagram. '' jika kosong, null jika bukan link instagram.com.
String? normalisasiIg(String raw) {
  var v = raw.trim();
  if (v.isEmpty) return '';
  // Jika user hanya menulis instagram.com/akun, tambahkan https:// agar bisa diparse.
  if (!v.startsWith('http')) v = 'https://$v';
  final uri = Uri.tryParse(v);
  if (uri == null) return null;
  final host = uri.host.toLowerCase();
  // Hanya link instagram.com yang diterima, supaya link sembarang tidak lolos.
  if (host != 'instagram.com' && !host.endsWith('.instagram.com')) return null;
  return uri.toString();
}

String? validasiIg(String? v) {
  if (v == null || v.trim().isEmpty) return null; // opsional
  if (normalisasiIg(v) == null) {
    return 'Harus berupa link Instagram, contoh: https://www.instagram.com/akun';
  }
  return null;
}

Future<bool> bukaInstagram(String url) async {
  try {
    return await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
