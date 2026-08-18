import 'package:flutter/material.dart';

class AppColors {
  static const bg = Color(0xFF0A0E1A);
  static const surface = Color(0xFF111827);
  static const surface2 = Color(0xFF1C2333);
  static const surface3 = Color(0xFF242D3E);
  static const accent = Color(0xFF4F8EF7);
  static const accent2 = Color(0xFF7C5CFC);
  static const danger = Color(0xFFF05252);
  static const warn = Color(0xFFF5A623);
  static const ok = Color(0xFF34D399);
  static const text = Color(0xFFF0F4FF);
  static const text2 = Color(0xFF8892AA);
  static const text3 = Color(0xFF4A5568);
  static const border = Color(0xFF1E2A40);
  static const border2 = Color(0xFF2A3855);

  static Color riskColor(String risk) {
    switch (risk) {
      case 'High':
        return const Color(0xFFF87171);
      case 'Medium':
        return const Color(0xFFFBBF24);
      case 'Low':
        return const Color(0xFF34D399);
      default:
        return text2;
    }
  }

  static Color riskBg(String risk) {
    switch (risk) {
      case 'High':
        return const Color(0xFF2D1515);
      case 'Medium':
        return const Color(0xFF2D2010);
      case 'Low':
        return const Color(0xFF0D2D20);
      default:
        return surface2;
    }
  }
}

class AppTheme {
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accent,
      secondary: AppColors.accent2,
      surface: AppColors.surface,
      error: AppColors.danger,
    ),
    fontFamily: 'sans-serif',
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surface,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: AppColors.text,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      iconTheme: IconThemeData(color: AppColors.text2),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface2,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.accent),
      ),
      labelStyle:
      const TextStyle(color: AppColors.text2, fontSize: 13),
      hintStyle:
      const TextStyle(color: AppColors.text3, fontSize: 13),
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(
            horizontal: 20, vertical: 12),
        textStyle: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600),
        elevation: 0,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style:
      TextButton.styleFrom(foregroundColor: AppColors.accent),
    ),
    dividerTheme: const DividerThemeData(
        color: AppColors.border, thickness: 1),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: AppColors.surface,
      selectedIconTheme:
      IconThemeData(color: AppColors.accent),
      unselectedIconTheme:
      IconThemeData(color: AppColors.text2),
      selectedLabelTextStyle: TextStyle(
          color: AppColors.accent,
          fontSize: 12,
          fontWeight: FontWeight.w600),
      unselectedLabelTextStyle:
      TextStyle(color: AppColors.text2, fontSize: 12),
      indicatorColor: Color(0x1F4F8EF7),
    ),
  );
}
