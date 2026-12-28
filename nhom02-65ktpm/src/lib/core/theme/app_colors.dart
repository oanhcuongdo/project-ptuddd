import 'package:flutter/material.dart';

/// Bảng màu NutriTrack: xanh lá đậm (hành động) + vàng nghệ (nhận diện).
class AppColors {
  AppColors._();

  /// Vàng nghệ: nền của "Bát hôm nay", icon ứng dụng và màn hình khởi động.
  static const Color turmeric = Color(0xFFFFC94A);

  /// Mực xanh đen: chữ và nét mặt của chiếc bát.
  static const Color ink = Color(0xFF16241D);

  static const ColorScheme light = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF0B6B4B),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFDCF1E1),
    onPrimaryContainer: Color(0xFF08402D),
    secondary: Color(0xFFA86200),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFFFEDBF),
    onSecondaryContainer: Color(0xFF4A3000),
    tertiary: Color(0xFF6B5200),
    onTertiary: Colors.white,
    tertiaryContainer: turmeric,
    onTertiaryContainer: Color(0xFF2A2000),
    error: Color(0xFFB3261E),
    onError: Colors.white,
    surface: Colors.white,
    onSurface: ink,
    onSurfaceVariant: Color(0xFF55645B),
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Color(0xFFFAFCF8),
    surfaceContainer: Color(0xFFF1F5EE),
    surfaceContainerHigh: Color(0xFFEAF0E7),
    surfaceContainerHighest: Color(0xFFE2E9DF),
    outline: Color(0xFF8A988F),
    outlineVariant: Color(0xFFDAE2D7),
  );

  static const ColorScheme dark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF6BD6A2),
    onPrimary: Color(0xFF00341F),
    primaryContainer: Color(0xFF174A35),
    onPrimaryContainer: Color(0xFFC5F0D6),
    secondary: Color(0xFFF2B84B),
    onSecondary: Color(0xFF3A2700),
    secondaryContainer: Color(0xFF4A3A12),
    onSecondaryContainer: Color(0xFFFFE7AE),
    tertiary: Color(0xFFFFD779),
    onTertiary: Color(0xFF3A2D00),
    tertiaryContainer: Color(0xFF43360D),
    onTertiaryContainer: Color(0xFFFFEBB8),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    surface: Color(0xFF19221D),
    onSurface: Color(0xFFECF2EC),
    onSurfaceVariant: Color(0xFFA9B7AD),
    surfaceContainerLowest: Color(0xFF0B110E),
    surfaceContainerLow: Color(0xFF19221D),
    surfaceContainer: Color(0xFF1E2823),
    surfaceContainerHigh: Color(0xFF26312B),
    surfaceContainerHighest: Color(0xFF303C35),
    outline: Color(0xFF7C8B81),
    outlineVariant: Color(0xFF34413A),
  );

  static const Color backgroundLight = Color(0xFFF1F5EE);
  static const Color backgroundDark = Color(0xFF0F1613);
}
