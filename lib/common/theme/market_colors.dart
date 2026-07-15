import 'package:flutter/material.dart';

/// 行情颜色市场习惯：大陆涨红跌绿；美股相反
enum MarketRegion {
  mainlandChina,
  unitedStates,
}

/// 动态涨跌色，挂到 ThemeExtension，业务侧统一从 Theme 读取
@immutable
class MarketColors extends ThemeExtension<MarketColors> {
  const MarketColors({
    required this.region,
    required this.up,
    required this.down,
  });

  final MarketRegion region;
  final Color up;
  final Color down;

  static const mainlandChina = MarketColors(
    region: MarketRegion.mainlandChina,
    up: Color(0xFFE53935),
    down: Color(0xFF43A047),
  );

  static const unitedStates = MarketColors(
    region: MarketRegion.unitedStates,
    up: Color(0xFF43A047),
    down: Color(0xFFE53935),
  );

  factory MarketColors.forRegion(MarketRegion region) {
    return switch (region) {
      MarketRegion.mainlandChina => mainlandChina,
      MarketRegion.unitedStates => unitedStates,
    };
  }

  Color trend(bool isUp) => isUp ? up : down;

  Color trendOf(double change) => trend(change >= 0);

  /// 列表背景：左侧涨跌色 → 右侧透明
  LinearGradient itemGradient(bool isUp, {double leftAlpha = 0.28}) {
    final c = trend(isUp);
    return LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        c.withValues(alpha: leftAlpha),
        c.withValues(alpha: 0),
      ],
    );
  }

  /// AppBar 等深色底上的前景色（白字保证对比）
  Color get onTrend => Colors.white;

  static MarketColors of(BuildContext context) {
    return Theme.of(context).extension<MarketColors>() ?? mainlandChina;
  }

  @override
  MarketColors copyWith({
    MarketRegion? region,
    Color? up,
    Color? down,
  }) {
    return MarketColors(
      region: region ?? this.region,
      up: up ?? this.up,
      down: down ?? this.down,
    );
  }

  @override
  MarketColors lerp(ThemeExtension<MarketColors>? other, double t) {
    if (other is! MarketColors) return this;
    return MarketColors(
      region: t < 0.5 ? region : other.region,
      up: Color.lerp(up, other.up, t)!,
      down: Color.lerp(down, other.down, t)!,
    );
  }
}
