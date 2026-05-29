import 'package:flutter/material.dart';

class AppColors {
  static const Color kylyYellow = Color(0xFFFFD60A);
  static const Color kylyBlue = Color(0xFF1D3557);
  static const Color kylyRed = Color(0xFFE63946);
  static const Color ink = Color(0xFF0F1115);
  static const Color inkSoft = Color(0xFF5B6270);
  static const Color screenBg = Color(0xFFF6F7F9);
  static const Color line = Color(0xFFE3E6EB);
  static const Color lineStrong = Color(0xFFC9CDD4);
  static const Color success = Color(0xFF00A86B);
  static const Color successBg = Color(0xFFD4F4E2);
  static const Color warning = Color(0xFFFF8C00);
  static const Color warningBg = Color(0xFFFFE8CC);
  static const Color danger = Color(0xFFD62828);
  static const Color dangerBg = Color(0xFFFDE2E2);
  static const Color multiPurple = Color(0xFF7B2CBF);
  static const Color multiBg = Color(0xFFEDE0FA);
  static const Color accent = Color(0xFF0066FF);
}

class AppTheme {
  static ThemeData get theme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.kylyYellow,
          primary: AppColors.ink,
          secondary: AppColors.kylyYellow,
          surface: AppColors.screenBg,
        ),
        scaffoldBackgroundColor: AppColors.screenBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.ink,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: AppColors.ink,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: AppColors.ink,
          ),
          headlineMedium: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: AppColors.ink,
          ),
          headlineSmall: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: AppColors.ink,
          ),
          bodyLarge: TextStyle(fontSize: 17, color: AppColors.ink),
          bodyMedium: TextStyle(fontSize: 15, color: AppColors.ink),
          bodySmall: TextStyle(fontSize: 13, color: AppColors.inkSoft),
          labelSmall: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.12,
            color: AppColors.inkSoft,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.ink,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            textStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.ink,
            side: const BorderSide(color: AppColors.lineStrong, width: 1.5),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            textStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppColors.line),
          ),
        ),
        dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1),
      );
}
