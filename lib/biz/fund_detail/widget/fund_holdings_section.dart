import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/theme/market_colors.dart';
import '../util/fund_detail_util.dart';

class FundHoldingsHeaderDelegate extends SliverPersistentHeaderDelegate {
  FundHoldingsHeaderDelegate({
    required this.reportDate,
    required this.count,
  });

  final String? reportDate;
  final int count;

  @override
  double get minExtent => 48;

  @override
  double get maxExtent => 48;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final bg = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Material(
      elevation: overlapsContent || shrinkOffset > 0 ? 1 : 0,
      color: bg,
      child: Container(
        height: maxExtent,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Text('持仓明细', style: AppTextStyles.title(fontSize: 16)),
            const SizedBox(width: 8),
            Text(
              reportDate == null || reportDate!.isEmpty
                  ? '共 $count 只'
                  : '截至 $reportDate · $count 只',
              style: AppTextStyles.caption(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant FundHoldingsHeaderDelegate oldDelegate) {
    return oldDelegate.reportDate != reportDate || oldDelegate.count != count;
  }
}

class FundHoldingTile extends StatelessWidget {
  const FundHoldingTile({super.key, required this.holding});

  final FundHolding holding;

  @override
  Widget build(BuildContext context) {
    final chg = holding.changePercent;
    final accent = chg == null ? null : MarketColors.of(context).trendOf(chg);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return ListTile(
      dense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      title: Text(holding.name, style: AppTextStyles.title(fontSize: 16)),
      subtitle: Text(
        holding.code,
        style: AppTextStyles.code(fontSize: 13, color: muted),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            FundDetailUtil.formatWeight(holding.weight),
            style: AppTextStyles.number(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            chg == null ? (holding.changeType ?? '--') : FundDetailUtil.formatChangePercent(chg),
            style: AppTextStyles.number(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: accent ?? muted,
            ),
          ),
        ],
      ),
    );
  }
}
