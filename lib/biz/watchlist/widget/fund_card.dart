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
    this.yesterdayChangePercent,
    this.dragHandle,
    this.onMoveToGroup,
  });

  final WatchFund fund;
  final FundValuation? valuation;
  final bool loading;
  final String? error;
  final WatchlistDisplayMode displayMode;
  final VoidCallback onOpen;
  final Future<void> Function() onDelete;
  final double? yesterdayChangePercent;
  final Widget? dragHandle;
  final VoidCallback? onMoveToGroup;

  @override
  Widget build(BuildContext context) {
    final v = valuation;
    final market = MarketColors.of(context);
    final today = WatchlistUtil.todayRealtimePnl(
      fund.positionAmount,
      v?.estimatedChangePercent,
    );
    final yesterday = WatchlistUtil.yesterdayPnl(
      fund.positionAmount,
      yesterdayChangePercent,
    );
    final total = WatchlistUtil.totalPnl(fund.positionAmount, fund.costAmount);
    final isUp = displayMode == WatchlistDisplayMode.profit && today != null
        ? today >= 0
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
                  if (dragHandle != null) ...[
                    dragHandle!,
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fund.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.title(fontSize: 17),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          fund.code,
                          style: AppTextStyles.code(fontSize: 14, color: muted),
                        ),
                        if (error != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            error!,
                            style: AppTextStyles.caption(
                              fontSize: 13,
                              color: Colors.orange.shade800,
                            ),
                          ),
                        ] else if (v != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _subtitle(v, today, yesterday, total),
                            style: AppTextStyles.number(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (onMoveToGroup != null)
                    IconButton(
                      tooltip: '移动到分组',
                      visualDensity: VisualDensity.compact,
                      onPressed: onMoveToGroup,
                      icon: Icon(Icons.folder_outlined, size: 20, color: muted),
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
                      today: today,
                      yesterday: yesterday,
                      total: total,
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

  String _subtitle(
    FundValuation v,
    double? today,
    double? yesterday,
    double? total,
  ) {
    if (displayMode == WatchlistDisplayMode.profit && fund.hasPosition) {
      final y = yesterday == null ? '昨--' : '昨${WatchlistUtil.formatMoney(yesterday)}';
      final t = total == null ? '总--' : '总${WatchlistUtil.formatMoney(total)}';
      return '持仓 ${WatchlistUtil.formatAmount(fund.positionAmount!)} · $y · $t';
    }
    return WatchlistUtil.valuationSubtitle(v);
  }
}

class _TrailingMetrics extends StatelessWidget {
  const _TrailingMetrics({
    required this.displayMode,
    required this.valuation,
    required this.today,
    required this.yesterday,
    required this.total,
    required this.hasPosition,
    required this.accent,
  });

  final WatchlistDisplayMode displayMode;
  final FundValuation valuation;
  final double? today;
  final double? yesterday;
  final double? total;
  final bool hasPosition;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    if (displayMode == WatchlistDisplayMode.profit) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            hasPosition && today != null ? WatchlistUtil.formatMoney(today!) : '--',
            style: AppTextStyles.metric(
              fontSize: 22,
              color: hasPosition && today != null ? accent : null,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            hasPosition ? '当日实时' : '未设持仓',
            style: AppTextStyles.caption(fontSize: 13, color: muted),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          WatchlistUtil.formatNav(valuation.estimatedNav),
          style: AppTextStyles.metric(fontSize: 22, color: accent),
        ),
        const SizedBox(height: 2),
        Text(
          WatchlistUtil.formatChangePercent(valuation.estimatedChangePercent),
          style: AppTextStyles.metricSecondary(fontSize: 15, color: accent),
        ),
      ],
    );
  }
}
