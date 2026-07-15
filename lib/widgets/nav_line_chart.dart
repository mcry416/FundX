import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/fund_models.dart';

class NavLineChart extends StatelessWidget {
  const NavLineChart({super.key, required this.points, this.isIntraday = false});

  final List<NavPoint> points;
  final bool isIntraday;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return const Center(child: Text('暂无足够数据绘制走势'));
    }

    final values = points.map((p) => p.value).toList();
    final minY = values.reduce((a, b) => a < b ? a : b);
    final maxY = values.reduce((a, b) => a > b ? a : b);
    final pad = ((maxY - minY) * 0.08).clamp(0.001, 999.0);
    final up = points.last.value >= points.first.value;
    final color = up ? const Color(0xFFE53935) : const Color(0xFF43A047);

    final spots = <FlSpot>[
      for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].value),
    ];

    final dateFmt = DateFormat(isIntraday ? 'HH:mm' : 'MM-dd');

    return LineChart(
      LineChartData(
        minY: minY - pad,
        maxY: maxY + pad,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: ((maxY - minY) / 4).clamp(0.001, 100),
          getDrawingHorizontalLine: (v) => FlLine(
            color: Colors.grey.withValues(alpha: 0.2),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toStringAsFixed(3),
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: (points.length / 4).clamp(1, 999).toDouble(),
              getTitlesWidget: (value, meta) {
                final i = value.round();
                if (i < 0 || i >= points.length) return const SizedBox.shrink();
                if (i != 0 && i != points.length - 1 && i % ((points.length / 4).ceil()) != 0) {
                  return const SizedBox.shrink();
                }
                return Text(
                  dateFmt.format(points[i].date),
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          handleBuiltInTouches: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (touched) {
              return touched.map((t) {
                final p = points[t.x.toInt()];
                final label = isIntraday
                    ? DateFormat('HH:mm').format(p.date)
                    : DateFormat('yyyy-MM-dd').format(p.date);
                return LineTooltipItem(
                  '$label\n${p.value.toStringAsFixed(4)}',
                  const TextStyle(color: Colors.white, fontSize: 12),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.18,
            color: color,
            barWidth: 2.2,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withValues(alpha: 0.28),
                  color.withValues(alpha: 0.02),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class IntradayLineChart extends StatelessWidget {
  const IntradayLineChart({super.key, required this.points});

  final List<IntradayPoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return const Center(child: Text('暂无分时估值（非交易时段或接口无数据）'));
    }

    final now = DateTime.now();
    final asNav = [
      for (final p in points)
        NavPoint(
          date: _parseTodayTime(now, p.time),
          value: p.value,
          changePercent: p.changePercent,
        ),
    ];
    return NavLineChart(points: asNav, isIntraday: true);
  }

  DateTime _parseTodayTime(DateTime now, String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return now;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return DateTime(now.year, now.month, now.day, h, m);
  }
}
