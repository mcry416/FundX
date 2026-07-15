import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/theme/market_colors.dart';
import '../util/fund_detail_util.dart';

/// 顶部报价板
class FundQuoteBoard extends StatelessWidget {
  const FundQuoteBoard({super.key, required this.valuation});

  final FundValuation valuation;

  @override
  Widget build(BuildContext context) {
    final accent = MarketColors.of(context).trend(valuation.isUp);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                FundDetailUtil.formatNav(valuation.estimatedNav),
                style: AppTextStyles.metric(fontSize: 32, color: accent),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  FundDetailUtil.formatChangePercent(
                    valuation.estimatedChangePercent,
                  ),
                  style: AppTextStyles.metricSecondary(fontSize: 16, color: accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Cell(
                  label: '单位净值',
                  value: FundDetailUtil.formatNav(valuation.nav),
                ),
              ),
              Expanded(
                child: _Cell(
                  label: '净值日',
                  value: valuation.navDate.isEmpty ? '--' : valuation.navDate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            FundDetailUtil.metaLine(valuation),
            style: AppTextStyles.number(fontSize: 12, color: muted),
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption(color: Colors.grey)),
        const SizedBox(height: 2),
        Text(value, style: AppTextStyles.number(fontSize: 14, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
