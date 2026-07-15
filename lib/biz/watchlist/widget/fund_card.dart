import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/theme/market_colors.dart';
import '../util/watchlist_util.dart';

class FundCard extends StatelessWidget {
  const FundCard({
    super.key,
    required this.fund,
    required this.valuation,
    required this.loading,
    required this.error,
    required this.displayMode,
    required this.onOpen,
    required this.onDelete,
  });

  final WatchFund fund;
  final FundValuation? valuation;
  final bool loading;
  final String? error;
  final WatchlistDisplayMode displayMode;
  final VoidCallback onOpen;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final v = valuation;
    final market = MarketColors.of(context);
    final pnl = WatchlistUtil.estimatedPnl(
      fund.positionAmount,
      v?.estimatedChangePercent,
    );
    final isUp = displayMode == WatchlistDisplayMode.profit && pnl != null
        ? pnl >= 0
        : (v?.isUp ?? true);
    final accent = market.trend(isUp);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Dismissible(
      key: ValueKey(fund.code),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('移除自选'),
                content: Text('确定移除 ${fund.name}（${fund.code}）？'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('移除')),
                ],
              ),
            ) ??
            false;
      },
      onDismissed: (_) => onDelete(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onOpen,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
              gradient: market.itemGradient(isUp),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fund.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.title(),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          fund.code,
                          style: AppTextStyles.code(color: muted),
                        ),
                        if (error != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            error!,
                            style: AppTextStyles.caption(color: Colors.orange.shade800),
                          ),
                        ] else if (v != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _subtitle(v),
                            style: AppTextStyles.number(fontSize: 12, color: muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (loading)
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else if (v != null)
                    _TrailingMetrics(
                      displayMode: displayMode,
                      valuation: v,
                      pnl: pnl,
                      hasPosition: fund.hasPosition,
                      accent: accent,
                    )
                  else
                    Text('--', style: AppTextStyles.number()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _subtitle(FundValuation v) {
    if (displayMode == WatchlistDisplayMode.profit && fund.hasPosition) {
      return '持仓 ${WatchlistUtil.formatAmount(fund.positionAmount!)} · '
          '${WatchlistUtil.formatChangePercent(v.estimatedChangePercent)}';
    }
    return WatchlistUtil.valuationSubtitle(v);
  }
}

class _TrailingMetrics extends StatelessWidget {
  const _TrailingMetrics({
    required this.displayMode,
    required this.valuation,
    required this.pnl,
    required this.hasPosition,
    required this.accent,
  });

  final WatchlistDisplayMode displayMode;
  final FundValuation valuation;
  final double? pnl;
  final bool hasPosition;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    if (displayMode == WatchlistDisplayMode.profit) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            hasPosition && pnl != null
                ? WatchlistUtil.formatMoney(pnl!)
                : '--',
            style: AppTextStyles.metric(
              color: hasPosition && pnl != null ? accent : null,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            hasPosition
                ? WatchlistUtil.formatChangePercent(valuation.estimatedChangePercent)
                : '未设持仓',
            style: AppTextStyles.metricSecondary(
              color: hasPosition ? accent : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          WatchlistUtil.formatNav(valuation.estimatedNav),
          style: AppTextStyles.metric(color: accent),
        ),
        const SizedBox(height: 2),
        Text(
          WatchlistUtil.formatChangePercent(valuation.estimatedChangePercent),
          style: AppTextStyles.metricSecondary(color: accent),
        ),
      ],
    );
  }
}
