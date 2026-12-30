// Tema aplikasi: warna (AppColors), gaya teks (AppText), dan ThemeData utama (AppTheme).

import 'package:flutter/material.dart';

/// Palet: biru gelap #0B2A4F, aksen biru langit lembut, garis putih tipis.
class AppColors {
  AppColors._();
  // Latar: biru gelap #0B2A4F, kalem dan tidak mencolok.
  static const lantai = Color(0xFF0B2A4F);      // latar utama
  static const lantaiGelap = Color(0xFF071E3A); // navigasi bawah, field input
  static const kartu = Color(0xFF123A63);       // kartu dan panel
  static const kartuHover = Color(0xFF17466F);  // kartu saat disentuh
  // Aksen: biru langit lembut, jelas terlihat di atas latar gelap.
  static const aksen = Color(0xFF8EC5EE);
  static const tinta = Color(0xFF000000);       // teks hitam di atas tombol aksen
  static const teks = Color(0xFFFFFFFF);        // semua teks dan angka: putih
  static const redup = Color(0xFFFFFFFF);       // teks sekunder: putih juga
  static const garis = Color(0x2EFFFFFF);       // putih ±18%, garis tipis
  static const galat = Color(0xFFFF8A80);
  static const peta = Color(0xFFE53935);        // merah: marker dan ikon lokasi di peta

  /// Gradien kartu: biru gelap yang halus.
  static const gradKartu = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF17436F), Color(0xFF0E3157)],
  );
  static const gradKartuHover = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1D4F7E), Color(0xFF123A62)],
  );

  /// Pengganti withOpacity (aman di semua versi Flutter).
  static Color a(Color c, double o) => c.withAlpha((o * 255).round());
}

class AppText {
  AppText._();
  static const hero = TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.w800,
      height: 1.08,
      letterSpacing: -1.2,
      color: AppColors.teks);
  static const bagian = TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w800,
      height: 1.15,
      letterSpacing: -0.5,
      color: AppColors.teks);
  static const redup =
      TextStyle(fontSize: 15, height: 1.4, color: AppColors.redup);
}

class AppTheme {
  AppTheme._();

  static ThemeData get tema {
    final skema = ColorScheme.fromSeed(
      seedColor: AppColors.aksen,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.aksen,
      onPrimary: AppColors.tinta,
      secondary: AppColors.aksen,
      surface: AppColors.lantai,
      onSurface: AppColors.teks,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: skema,
      scaffoldBackgroundColor: AppColors.lantai,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.teks,
        titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: AppColors.teks),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.aksen,
          foregroundColor: AppColors.tinta,
          minimumSize: const Size(64, 48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.aksen),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.aksen,
        foregroundColor: AppColors.tinta,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.lantaiGelap,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.aksen,
        height: 68,
        labelTextStyle: const WidgetStatePropertyAll(TextStyle(
            fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.teks)),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? AppColors.tinta
                : AppColors.redup)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.kartuHover,
        contentTextStyle: const TextStyle(color: AppColors.teks),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: AppColors.aksen),
    );
  }
}

/// Dekorasi field seragam: border setebal garis lapangan, fokus berwarna aksen.
InputDecoration fieldDeco(String label, IconData icon, {Widget? suffix}) {
  OutlineInputBorder b(Color c, [double w = 1.5]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, size: 20),
    suffixIcon: suffix,
    filled: true,
    fillColor: AppColors.a(AppColors.lantaiGelap, .55),
    labelStyle: const TextStyle(color: AppColors.redup),
    prefixIconColor: AppColors.redup,
    suffixIconColor: AppColors.redup,
    border: b(AppColors.garis),
    enabledBorder: b(AppColors.garis),
    focusedBorder: b(AppColors.aksen, 2),
    errorBorder: b(AppColors.galat),
    focusedErrorBorder: b(AppColors.galat, 2),
  );
}