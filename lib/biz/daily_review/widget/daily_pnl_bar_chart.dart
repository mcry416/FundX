import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/theme/market_colors.dart';

class DailyPnlBarItem {
  const DailyPnlBarItem({
    required this.label,
    required this.pnl,
  });

  final String label;
  final double pnl;
}

/// 今日各基贡献条形图（带入场动画）
class DailyPnlBarChart extends StatefulWidget {
  const DailyPnlBarChart({
    super.key,
    required this.items,
    required this.play,
  });

  final List<DailyPnlBarItem> items;
  final bool play;

  @override
  State<DailyPnlBarChart> createState() => _DailyPnlBarChartState();
}

class _DailyPnlBarChartState extends State<DailyPnlBarChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _t;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _t = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    if (widget.play) _controller.forward();
  }

  @override
  void didUpdateWidget(covariant DailyPnlBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.play && !oldWidget.play) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return Center(
        child: Text('暂无持仓收益数据', style: AppTextStyles.caption()),
      );
    }

    final market = MarketColors.of(context);
    final maxAbs = widget.items
        .map((e) => e.pnl.abs())
        .fold<double>(1, (a, b) => a > b ? a : b);

    return AnimatedBuilder(
      animation: _t,
      builder: (context, _) {
        final k = _t.value;
        return BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: maxAbs * 1.25,
            minY: -maxAbs * 1.25,
            extraLinesData: ExtraLinesData(
              horizontalLines: [
                HorizontalLine(
                  y: 0,
                  color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.5),
                  strokeWidth: 1,
                ),
              ],
            ),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: maxAbs / 2,
              getDrawingHorizontalLine: (v) => FlLine(
                color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.15),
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
                  reservedSize: 44,
                  getTitlesWidget: (v, meta) {
                    if (v == meta.max || v == meta.min) {
                      return const SizedBox.shrink();
                    }
                    return Text(
                      v.toStringAsFixed(0),
                      style: AppTextStyles.chart(),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 36,
                  getTitlesWidget: (v, meta) {
                    final i = v.toInt();
                    if (i < 0 || i >= widget.items.length) {
                      return const SizedBox.shrink();
                    }
                    final name = widget.items[i].label;
                    final short = name.length > 4 ? '${name.substring(0, 4)}…' : name;
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(short, style: AppTextStyles.chart()),
                    );
                  },
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < widget.items.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: widget.items[i].pnl * k,
                      width: widget.items.length <= 4 ? 22 : 14,
                      borderRadius: BorderRadius.circular(4),
                      color: market.trend(widget.items[i].pnl >= 0),
                    ),
                  ],
                ),
            ],
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  final item = widget.items[group.x.toInt()];
                  return BarTooltipItem(
                    '${item.label}\n${item.pnl >= 0 ? '+' : ''}${item.pnl.toStringAsFixed(2)}',
                    AppTextStyles.number(fontSize: 12, color: Colors.white),
                  );
                },
              ),
            ),
          ),
          duration: Duration.zero,
        );
      },
    );
  }
}
