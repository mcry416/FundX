import 'package:flutter/material.dart';

import 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
          brightness: Brightness.light,
        ),
      );

  static ThemeData get dark => _build(
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF90CAF9),
          brightness: Brightness.dark,
        ),
      );

  static ThemeData _build(ColorScheme scheme) {
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: AppFonts.alibabaSans,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: AppFonts.alibabaSans,
        fontFamilyFallback: const [AppFonts.din],
      ),
      primaryTextTheme: base.primaryTextTheme.apply(
        fontFamily: AppFonts.alibabaSans,
        fontFamilyFallback: const [AppFonts.din],
      ),
      appBarTheme: base.appBarTheme.copyWith(
        titleTextStyle: AppTextStyles.title(
          fontSize: 18,
          color: scheme.onSurface,
        ),
      ),
    );
  }
}
