import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/theme/market_colors.dart';
import '../util/fund_detail_util.dart';
import 'fund_chart_landscape_page.dart';
import 'nav_line_chart.dart';

class FundChartSection extends StatelessWidget {
  const FundChartSection({
    super.key,
    required this.fund,
    required this.period,
    required this.intraday,
    required this.navPoints,
    required this.chartLoading,
    required this.onSelectPeriod,
    this.onScrub,
  });

  final WatchFund fund;
  final ChartPeriod period;
  final List<IntradayPoint> intraday;
  final List<NavPoint> navPoints;
  final bool chartLoading;
  final ValueChanged<ChartPeriod> onSelectPeriod;
  final ChartScrubCallback? onScrub;

  @override
  Widget build(BuildContext context) {
    final rangeChg = period.isIntraday
        ? (intraday.isEmpty ? null : intraday.last.changePercent)
        : FundDetailUtil.rangeChangePercent(navPoints);
    final accent = rangeChg == null
        ? Colors.grey
        : MarketColors.of(context).trendOf(rangeChg);

    return Container(
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: ChartPeriod.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final p = ChartPeriod.values[index];
                final selected = p == period;
                return ChoiceChip(
                  label: Text(p.label),
                  selected: selected,
                  onSelected: (_) => onSelectPeriod(p),
                  labelStyle: AppTextStyles.caption(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                  selectedColor: Theme.of(context).colorScheme.primary,
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
            child: Row(
              children: [
                if (rangeChg != null)
                  Text(
                    '区间 ${FundDetailUtil.formatChangePercent(rangeChg)}',
                    style: AppTextStyles.number(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  )
                else
                  const SizedBox.shrink(),
                const Spacer(),
                IconButton(
                  tooltip: '横屏查看',
                  onPressed: () => _openLandscape(context),
                  icon: const Icon(Icons.screen_rotation_alt_outlined, size: 20),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 220,
            child: chartLoading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 16, 8),
                    child: period.isIntraday
                        ? IntradayLineChart(points: intraday, onScrub: onScrub)
                        : NavLineChart(points: navPoints, onScrub: onScrub),
                  ),
          ),
        ],
      ),
    );
  }

  void _openLandscape(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => FundChartLandscapePage(
          fund: fund,
          period: period,
          intraday: intraday,
          navPoints: navPoints,
        ),
      ),
    );
  }
}
