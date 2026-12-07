import 'package:flutter/material.dart';

const Color navy = Color(0xFF003366);
const Color orange = Color(0xFFF5A623);
const Color ink = Color(0xFF1A1A1A);
const Color muted = Color(0xFF6C757D);
const Color line = Color(0xFFE3E3E3);
const Color surface = Color(0xFFF5F5F5);
const Color danger = Color(0xFFC0392B);

ThemeData rakTheme() {
  const radius = BorderRadius.all(Radius.circular(8));
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: c, width: w),
      );

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: Colors.white,
    colorScheme: ColorScheme.fromSeed(
      seedColor: navy,
      primary: navy,
      secondary: orange,
      error: danger,
      surface: Colors.white,
    ),
    textTheme: const TextTheme(
      bodyMedium: TextStyle(fontSize: 16, height: 1.6, color: ink),
      bodySmall: TextStyle(fontSize: 14, color: muted),
    ).apply(fontFamily: 'Roboto'),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: const TextStyle(color: Color(0xFFADB5BD)),
      border: border(line),
      enabledBorder: border(line),
      focusedBorder: border(navy, 2),
      errorBorder: border(danger),
      focusedErrorBorder: border(danger, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: orange,
        foregroundColor: ink,
        minimumSize: const Size.fromHeight(50),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: navy,
        minimumSize: const Size.fromHeight(50),
        side: const BorderSide(color: line, width: 1.5),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
