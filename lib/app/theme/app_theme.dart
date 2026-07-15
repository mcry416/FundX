import 'package:flutter/material.dart';

import '../../common/theme/market_colors.dart';
import 'app_skin.dart';
import 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  static ThemeData of({
    required AppSkin skin,
    required Brightness brightness,
    MarketRegion region = MarketRegion.mainlandChina,
  }) {
    final scheme = switch (skin) {
      AppSkin.classic => _classicScheme(brightness),
      AppSkin.tech => _techScheme(brightness),
      AppSkin.cyberpunk => _cyberpunkScheme(brightness),
    };
    return _build(scheme, region: region, skin: skin);
  }

  /// 兼容旧调用
  static ThemeData light({
    MarketRegion region = MarketRegion.mainlandChina,
    AppSkin skin = AppSkin.classic,
  }) =>
      of(skin: skin, brightness: Brightness.light, region: region);

  static ThemeData dark({
    MarketRegion region = MarketRegion.mainlandChina,
    AppSkin skin = AppSkin.classic,
  }) =>
      of(skin: skin, brightness: Brightness.dark, region: region);

  static ColorScheme _classicScheme(Brightness brightness) {
    return ColorScheme.fromSeed(
      seedColor: const Color(0xFF1565C0),
      brightness: brightness,
    );
  }

  /// 科技风：深空蓝底 + 电青强调
  static ColorScheme _techScheme(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const ColorScheme.dark(
        primary: Color(0xFF00E5FF),
        onPrimary: Color(0xFF00363A),
        primaryContainer: Color(0xFF004F56),
        onPrimaryContainer: Color(0xFF6FF6FF),
        secondary: Color(0xFF82B1FF),
        onSecondary: Color(0xFF002C6B),
        secondaryContainer: Color(0xFF1A3A6E),
        onSecondaryContainer: Color(0xFFD6E3FF),
        tertiary: Color(0xFF69F0AE),
        onTertiary: Color(0xFF003822),
        surface: Color(0xFF0B1220),
        onSurface: Color(0xFFE3EEFF),
        surfaceContainerHighest: Color(0xFF162033),
        onSurfaceVariant: Color(0xFFA8B8D0),
        outline: Color(0xFF3D4F6A),
        error: Color(0xFFFF8A80),
        onError: Color(0xFF690005),
      );
    }
    return const ColorScheme.light(
      primary: Color(0xFF007C91),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFB2EBF2),
      onPrimaryContainer: Color(0xFF00363D),
      secondary: Color(0xFF2962FF),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFD6E3FF),
      onSecondaryContainer: Color(0xFF001A41),
      tertiary: Color(0xFF00897B),
      onTertiary: Color(0xFFFFFFFF),
      surface: Color(0xFFF4F8FC),
      onSurface: Color(0xFF0D1B2A),
      surfaceContainerHighest: Color(0xFFE0EBF5),
      onSurfaceVariant: Color(0xFF455A70),
      outline: Color(0xFF90A4AE),
      error: Color(0xFFB3261E),
      onError: Color(0xFFFFFFFF),
    );
  }

  /// 赛博朋克：近黑底 + 品红/青绿霓虹（以暗色为主）
  static ColorScheme _cyberpunkScheme(Brightness brightness) {
    // 赛博朋克统一走暗色调，即使系统是 light 也给「暗霓虹」方案
    return const ColorScheme.dark(
      primary: Color(0xFFFF2A6D),
      onPrimary: Color(0xFF2A0010),
      primaryContainer: Color(0xFF7A0035),
      onPrimaryContainer: Color(0xFFFFD0DE),
      secondary: Color(0xFF05D9E8),
      onSecondary: Color(0xFF002F33),
      secondaryContainer: Color(0xFF005964),
      onSecondaryContainer: Color(0xFFB8F7FF),
      tertiary: Color(0xFFFCEE0A),
      onTertiary: Color(0xFF2A2800),
      surface: Color(0xFF0A0118),
      onSurface: Color(0xFFF2E9FF),
      surfaceContainerHighest: Color(0xFF1A0B2E),
      onSurfaceVariant: Color(0xFFC4B0D9),
      outline: Color(0xFF6B4F8C),
      error: Color(0xFFFF6E6E),
      onError: Color(0xFF3B0000),
    );
  }

  static ThemeData _build(
    ColorScheme scheme, {
    required MarketRegion region,
    required AppSkin skin,
  }) {
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      brightness: scheme.brightness,
      fontFamily: AppFonts.alibabaSans,
      scaffoldBackgroundColor: scheme.surface,
    );

    final radius = switch (skin) {
      AppSkin.classic => 12.0,
      AppSkin.tech => 8.0,
      AppSkin.cyberpunk => 4.0,
    };

    return base.copyWith(
      extensions: <ThemeExtension<dynamic>>[
        MarketColors.forRegion(region),
      ],
      textTheme: base.textTheme.apply(
        fontFamily: AppFonts.alibabaSans,
        fontFamilyFallback: const [AppFonts.din],
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      primaryTextTheme: base.primaryTextTheme.apply(
        fontFamily: AppFonts.alibabaSans,
        fontFamilyFallback: const [AppFonts.din],
      ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: switch (skin) {
          AppSkin.classic => null,
          AppSkin.tech => scheme.surface,
          AppSkin.cyberpunk => scheme.surfaceContainerHighest,
        },
        foregroundColor: scheme.onSurface,
        elevation: skin == AppSkin.classic ? null : 0,
        titleTextStyle: AppTextStyles.title(
          fontSize: 18,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        elevation: skin == AppSkin.cyberpunk ? 0 : 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: skin == AppSkin.cyberpunk
              ? BorderSide(color: scheme.secondary.withValues(alpha: 0.35))
              : skin == AppSkin.tech
                  ? BorderSide(color: scheme.primary.withValues(alpha: 0.22))
                  : BorderSide.none,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outline.withValues(alpha: 0.35),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            skin == AppSkin.cyberpunk ? 8 : (skin == AppSkin.tech ? 12 : 16),
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.primary,
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: scheme.surface,
      ),
    );
  }
}
