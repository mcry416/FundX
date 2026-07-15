import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/theme/market_colors.dart';
import '../util/fund_detail_util.dart';
import 'nav_line_chart.dart';

/// 图表横屏全屏页
class FundChartLandscapePage extends StatefulWidget {
  const FundChartLandscapePage({
    super.key,
    required this.fund,
    required this.period,
    required this.intraday,
    required this.navPoints,
  });

  final WatchFund fund;
  final ChartPeriod period;
  final List<IntradayPoint> intraday;
  final List<NavPoint> navPoints;

  @override
  State<FundChartLandscapePage> createState() => _FundChartLandscapePageState();
}

class _FundChartLandscapePageState extends State<FundChartLandscapePage> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rangeChg = widget.period.isIntraday
        ? (widget.intraday.isEmpty ? null : widget.intraday.last.changePercent)
        : FundDetailUtil.rangeChangePercent(widget.navPoints);
    final accent = rangeChg == null
        ? Theme.of(context).colorScheme.onSurface
        : MarketColors.of(context).trendOf(rangeChg);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                  Expanded(
                    child: Text(
                      '${widget.fund.name} · ${widget.period.label}',
                      style: AppTextStyles.title(fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (rangeChg != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        FundDetailUtil.formatChangePercent(rangeChg),
                        style: AppTextStyles.number(fontSize: 14, color: accent),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 16, 12),
                child: widget.period.isIntraday
                    ? IntradayLineChart(points: widget.intraday)
                    : NavLineChart(points: widget.navPoints),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
