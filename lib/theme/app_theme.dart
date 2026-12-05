import 'package:flutter/material.dart';

/// FişApp Modern Finans Renk Paleti (Finans Mavisi & Zümrüt Yeşili)
class AppTheme {
  // Finans Mavisi Paleti (Modern Finance Blue)
  static const Color financeNavy = Color(0xFF0F172A);      // Koyu Gece Mavisi (Metin & Arka plan)
  static const Color financeNavyLight = Color(0xFF1E293B); // Kart ve yüzey tonu
  static const Color financeBlueDark = Color(0xFF1E3A8A);  // Derin Kraliyet Mavisi
  static const Color financeBlue = Color(0xFF2563EB);      // Ana Finans Mavisi
  static const Color financeBlueLight = Color(0xFF3B82F6); // Parlak Gökyüzü Mavisi
  static const Color financeBlueSubtle = Color(0xFFEFF6FF);// Çok Açık Mavi Zemin

  // Finans Yeşili Paleti (Emerald & Mint Green)
  static const Color financeGreenDark = Color(0xFF047857); // Derin Zümrüt Yeşili
  static const Color financeGreen = Color(0xFF059669);     // Başarı & Tasarruf Yeşili
  static const Color financeEmerald = Color(0xFF10B981);   // Canlı Zümrüt
  static const Color financeMint = Color(0xFF34D399);      // Nane Yeşili Vurgu
  static const Color financeGreenSubtle = Color(0xFFECFDF5);// Çok Açık Yeşil Zemin

  // Nötr Renkler (Açık & Koyu)
  static const Color backgroundLight = Color(0xFFF8FAFC);  // Slate 50
  static const Color surfaceLight = Color(0xFFFFFFFF);     // Beyaz
  static const Color textPrimaryLight = Color(0xFF0F172A); // Slate 900
  static const Color textSecondaryLight = Color(0xFF64748B); // Slate 500
  static const Color borderLight = Color(0xFFE2E8F0);      // Slate 200

  static const Color backgroundDark = Color(0xFF0A0F1D);   // Derin Finans Siyahı
  static const Color surfaceDark = Color(0xFF131D33);      // Slate Kart
  static const Color surfaceDarkCard = Color(0xFF1B2845);  // Vurgulu Kart
  static const Color textPrimaryDark = Color(0xFFF8FAFC);  // Beyazımsı Metin
  static const Color textSecondaryDark = Color(0xFF94A3B8);// Gri Metin
  static const Color borderDark = Color(0xFF263554);

  // Vurgu & Uyarı Renkleri
  static const Color warning = Color(0xFFF59E0B); // Amber
  static const Color danger = Color(0xFFEF4444);  // Kırmızı (Gider/Aşım)
  static const Color cardShadow = Color(0x0C000000);

  // Gradyanlar
  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF1E3A8A), Color(0xFF2563EB), Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient blueGradient = LinearGradient(
    colors: [Color(0xFF1E40AF), Color(0xFF2563EB), Color(0xFF3B82F6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    colors: [Color(0xFF059669), Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      primary: financeBlue,
      secondary: financeEmerald,
      tertiary: financeGreen,
      surface: surfaceLight,
      surfaceContainerHighest: Color(0xFFF1F5F9),
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: textPrimaryLight,
      error: danger,
    ),
    scaffoldBackgroundColor: backgroundLight,
    fontFamily: 'Segoe UI',
    appBarTheme: const AppBarTheme(
      elevation: 0,
      centerTitle: true,
      backgroundColor: Colors.transparent,
      foregroundColor: textPrimaryLight,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: textPrimaryLight,
      ),
    ),
    cardTheme: CardThemeData(
      color: surfaceLight,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: borderLight, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderLight),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderLight),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: financeBlue, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: danger, width: 1.5),
      ),
      hintStyle: const TextStyle(color: textSecondaryLight, fontSize: 14),
      labelStyle: const TextStyle(color: textSecondaryLight, fontSize: 14),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: financeBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFFF1F5F9),
      selectedColor: financeBlue.withValues(alpha: 0.15),
      labelStyle: const TextStyle(color: textPrimaryLight, fontSize: 12, fontWeight: FontWeight.w600),
      secondaryLabelStyle: const TextStyle(color: financeBlue, fontSize: 12, fontWeight: FontWeight.w700),
      side: const BorderSide(color: borderLight),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: financeBlueLight,
      secondary: financeEmerald,
      tertiary: financeMint,
      surface: surfaceDark,
      surfaceContainerHighest: surfaceDarkCard,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: textPrimaryDark,
      error: danger,
    ),
    scaffoldBackgroundColor: backgroundDark,
    fontFamily: 'Segoe UI',
    appBarTheme: const AppBarTheme(
      elevation: 0,
      centerTitle: true,
      backgroundColor: Colors.transparent,
      foregroundColor: textPrimaryDark,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: textPrimaryDark,
      ),
    ),
    cardTheme: CardThemeData(
      color: surfaceDark,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: borderDark, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceDarkCard,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderDark),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderDark),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: financeBlueLight, width: 1.8),
      ),
      hintStyle: const TextStyle(color: textSecondaryDark, fontSize: 14),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: financeBlueLight,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surfaceDarkCard,
      selectedColor: financeBlueLight.withValues(alpha: 0.25),
      labelStyle: const TextStyle(color: textPrimaryDark, fontSize: 12, fontWeight: FontWeight.w600),
      secondaryLabelStyle: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
      side: const BorderSide(color: borderDark),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}
