import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Theme Material 3 cho chế độ Sáng/Tối.
///
/// Hai theme dùng chung một hàm [_build] để luôn đồng bộ, chỉ khác bảng màu.
class AppTheme {
  AppTheme._();

  /// Be Vietnam Pro: thiết kế cho dấu tiếng Việt, giấy phép OFL.
  static const fontFamily = 'BeVietnamPro';

  // Tạo một lần rồi dùng lại (không tạo ThemeData mới mỗi lần rebuild).
  static final ThemeData lightTheme = _build(AppColors.light, AppColors.backgroundLight);

  static final ThemeData darkTheme = _build(AppColors.dark, AppColors.backgroundDark);

  static TextTheme _text(ColorScheme scheme) {
    TextStyle style(double size, FontWeight weight, double height, [double spacing = 0]) =>
        TextStyle(
          fontFamily: fontFamily,
          fontSize: size,
          fontWeight: weight,
          height: height,
          letterSpacing: spacing,
          color: scheme.onSurface,
        );
    return TextTheme(
      headlineMedium: style(28, FontWeight.w700, 1.2, -0.4),
      headlineSmall: style(24, FontWeight.w700, 1.25, -0.3),
      titleLarge: style(20, FontWeight.w700, 1.3, -0.2),
      titleMedium: style(16, FontWeight.w600, 1.35),
      titleSmall: style(14, FontWeight.w600, 1.4),
      bodyLarge: style(16, FontWeight.w400, 1.45),
      bodyMedium: style(14, FontWeight.w400, 1.5),
      bodySmall: style(12.5, FontWeight.w400, 1.45),
      labelLarge: style(14, FontWeight.w600, 1.3),
      labelMedium: style(12.5, FontWeight.w500, 1.3),
      labelSmall: style(11.5, FontWeight.w500, 1.3),
    );
  }

  static ThemeData _build(ColorScheme scheme, Color background) {
    final text = _text(scheme);
    final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    const buttonPadding = EdgeInsets.symmetric(horizontal: 18, vertical: 13);
    OutlineInputBorder field(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      textTheme: text,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        // Lề 0 để thẻ thẳng hàng với tiêu đề mục.
        margin: EdgeInsets.zero,
        color: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: rounded,
          padding: buttonPadding,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: rounded,
          padding: buttonPadding,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(shape: rounded, textStyle: text.labelLarge),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: scheme.surface,
          selectedBackgroundColor: scheme.primaryContainer,
          selectedForegroundColor: scheme.onPrimaryContainer,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: text.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        labelStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        border: field(scheme.outlineVariant),
        enabledBorder: field(scheme.outlineVariant),
        focusedBorder: field(scheme.primary, 2),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surface,
        selectedColor: scheme.primaryContainer,
        checkmarkColor: scheme.onPrimaryContainer,
        labelStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w500),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: text.titleMedium?.copyWith(fontSize: 15),
        subtitleTextStyle: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: rounded,
        contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onInverseSurface),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        highlightElevation: 3,
      ),
      bottomAppBarTheme: BottomAppBarThemeData(color: scheme.surface, elevation: 0),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: scheme.surface),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
    );
  }
}
