import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Warna utama aplikasi (Teal / Tosca yang identik dengan medis/kesehatan)
  static const Color primaryColor = Color(0xFF009688);
  static const Color secondaryColor = Color(0xFFE0F2F1);
  static const Color backgroundColor = Color(
    0xFFF8F9FA,
  ); // Putih sedikit abu agar lembut di mata

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        background: backgroundColor,
      ),
      // Menggunakan Google Fonts 'Poppins' untuk seluruh teks
      textTheme: GoogleFonts.poppinsTextTheme(),

      // Desain modern untuk AppBar (bersih, tanpa bayangan pekat)
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),

      // Desain modern untuk Kartu (Cards) dengan sudut melengkung halus
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16), // Sudut membulat modern
        ),
      ),

      // Desain tombol ElevatedButton yang tebal dan membulat
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
