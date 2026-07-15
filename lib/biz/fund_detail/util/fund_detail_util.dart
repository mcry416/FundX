import 'package:flutter/material.dart';

import '../../../common/models/fund_models.dart';

/// 详情页 IPO：图表数据转换、展示文案
class FundDetailUtil {
  FundDetailUtil._();

  static List<NavPoint> intradayToNavPoints(List<IntradayPoint> points) {
    final now = DateTime.now();
    return [
      for (final p in points)
        NavPoint(
          date: parseTodayTime(now, p.time),
          value: p.value,
          changePercent: p.changePercent,
        ),
    ];
  }

  static DateTime parseTodayTime(DateTime now, String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return now;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return DateTime(now.year, now.month, now.day, h, m);
  }

  static String formatNav(double value) => value.toStringAsFixed(4);

  static String formatChangePercent(double value) {
    final sign = value >= 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(2)}%';
  }

  static Color trendColor(bool isUp) =>
      isUp ? const Color(0xFFE53935) : const Color(0xFF43A047);

  static String metaLine(FundValuation v) {
    final est = v.estimateTime.isEmpty ? '--' : v.estimateTime;
    return '估值时间 $est · 净值日 ${v.navDate}';
  }
}
