import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/theme/market_colors.dart';
import '../../watchlist/util/watchlist_util.dart';
import '../data/ai_chat_state.dart';

/// 用户持仓消息：卡片列表 + 可点基金发起追问
class PortfolioMessageCard extends StatelessWidget {
  const PortfolioMessageCard({
    super.key,
    required this.message,
    required this.onAskAbout,
    required this.onAnalyzeAll,
    this.busy = false,
  });

  final AiChatMessage message;
  final void Function(PortfolioItemSnapshot item) onAskAbout;
  final VoidCallback onAnalyzeAll;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final items = message.portfolioItems ?? const <PortfolioItemSnapshot>[];
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final market = MarketColors.of(context);

    double totalPnl = 0;
    for (final i in items) {
      totalPnl += i.pnl;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_wallet_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 6),
              Text('我的持仓（估算）', style: AppTextStyles.title(fontSize: 15)),
              const Spacer(),
              Text(
                '合计 ${WatchlistUtil.formatMoney(totalPnl)}',
                style: AppTextStyles.metricSecondary(
                  color: market.trend(totalPnl >= 0),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '点选基金可追问 · 数据来自本地持仓与实时估值',
            style: AppTextStyles.caption(color: muted),
          ),
          const SizedBox(height: 10),
          for (final item in items) ...[
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: busy ? null : () => onAskAbout(item),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.title(fontSize: 14),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.code} · 持仓 ${WatchlistUtil.formatAmount(item.positionAmount)}',
                              style: AppTextStyles.number(fontSize: 12, color: muted),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            WatchlistUtil.formatMoney(item.pnl),
                            style: AppTextStyles.metricSecondary(
                              color: market.trend(item.isUp),
                            ),
                          ),
                          Text(
                            WatchlistUtil.formatChangePercent(item.changePercent),
                            style: AppTextStyles.number(
                              fontSize: 12,
                              color: market.trend(item.isUp),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.chevron_right, size: 18, color: muted),
                    ],
                  ),
                ),
              ),
            ),
            if (item != items.last) Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.5)),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonal(
              onPressed: busy ? null : onAnalyzeAll,
              child: const Text('请分析我的持仓'),
            ),
          ),
        ],
      ),
    );
  }
}
