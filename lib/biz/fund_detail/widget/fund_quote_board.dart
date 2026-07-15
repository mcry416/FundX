import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/theme/market_colors.dart';
import '../../watchlist/util/watchlist_util.dart';
import '../util/fund_detail_util.dart';

/// 顶部报价板 + 可选持仓金额 / 估算盈亏
class FundQuoteBoard extends StatelessWidget {
  const FundQuoteBoard({
    super.key,
    required this.valuation,
    required this.positionAmount,
    required this.onEditPosition,
    required this.onOpenAiChat,
  });

  final FundValuation valuation;
  final double? positionAmount;
  final VoidCallback onEditPosition;
  final VoidCallback onOpenAiChat;

  @override
  Widget build(BuildContext context) {
    final accent = MarketColors.of(context).trend(valuation.isUp);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final hasPosition = positionAmount != null && positionAmount! > 0;
    final pnl = WatchlistUtil.estimatedPnl(
      positionAmount,
      valuation.estimatedChangePercent,
    );
    final pnlAccent = pnl == null
        ? muted
        : MarketColors.of(context).trend(pnl >= 0);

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
          const SizedBox(height: 12),
          Material(
            color: Theme.of(context)
                .colorScheme
                .surfaceContainerHighest
                .withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: onEditPosition,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '持仓金额',
                            style: AppTextStyles.caption(color: muted),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            hasPosition
                                ? '¥ ${WatchlistUtil.formatAmount(positionAmount!)}'
                                : '未设置 · 点此填写',
                            style: AppTextStyles.number(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasPosition && pnl != null) ...[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '估算盈亏',
                            style: AppTextStyles.caption(color: muted),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            WatchlistUtil.formatMoney(pnl),
                            style: AppTextStyles.metric(
                              fontSize: 18,
                              color: pnlAccent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                    ],
                    Icon(Icons.edit_outlined, size: 18, color: muted),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: onOpenAiChat,
              icon: const Icon(Icons.auto_awesome, size: 18),
              label: Text('AI · 智者咨金', style: AppTextStyles.title(fontSize: 14)),
            ),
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
