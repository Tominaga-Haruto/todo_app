import 'package:flutter/material.dart';

/// アプリテーマ。阪大ブルーをシードカラーにした Material 3。
class AppTheme {
  AppTheme._();

  /// 阪大ブルー
  static const seedColor = Color(0xFF005BAC);

  static ThemeData get light => _base(Brightness.light);
  static ThemeData get dark => _base(Brightness.dark);

  static ThemeData _base(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
