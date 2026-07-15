import 'package:flutter/material.dart';

import '../../common/theme/market_colors.dart';
import 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light({MarketRegion region = MarketRegion.mainlandChina}) {
    return _build(
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF1565C0),
        brightness: Brightness.light,
      ),
      region: region,
    );
  }

  static ThemeData dark({MarketRegion region = MarketRegion.mainlandChina}) {
    return _build(
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF90CAF9),
        brightness: Brightness.dark,
      ),
      region: region,
    );
  }

  static ThemeData _build(
    ColorScheme scheme, {
    required MarketRegion region,
  }) {
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: AppFonts.alibabaSans,
    );

    return base.copyWith(
      extensions: <ThemeExtension<dynamic>>[
        MarketColors.forRegion(region),
      ],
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
