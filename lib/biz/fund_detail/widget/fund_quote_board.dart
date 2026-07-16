import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/theme/market_colors.dart';
import '../../watchlist/util/watchlist_util.dart';
import '../util/fund_detail_util.dart';

/// 顶部报价板 + 持仓/三项收益 + AI 入口
class FundQuoteBoard extends StatelessWidget {
  const FundQuoteBoard({
    super.key,
    required this.valuation,
    required this.positionAmount,
    required this.costAmount,
    required this.yesterdayChangePercent,
    required this.onEditPosition,
    required this.onOpenAiChat,
    this.scrubNav,
    this.scrubChangePercent,
  });

  final FundValuation valuation;
  final double? positionAmount;
  final double? costAmount;
  final double? yesterdayChangePercent;
  final VoidCallback onEditPosition;
  final VoidCallback onOpenAiChat;

  /// 图表滑动时临时展示的净值 / 涨跌幅；均为 null 表示显示最新估值
  final double? scrubNav;
  final double? scrubChangePercent;

  @override
  Widget build(BuildContext context) {
    final scrubbing = scrubNav != null;
    final displayNav = scrubNav ?? valuation.estimatedNav;
    final displayChange = scrubbing
        ? (scrubChangePercent ?? 0)
        : valuation.estimatedChangePercent;
    final accent = MarketColors.of(context).trend(displayChange >= 0);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final hasPosition = positionAmount != null && positionAmount! > 0;
    final today = WatchlistUtil.todayRealtimePnl(
      positionAmount,
      valuation.estimatedChangePercent,
    );
    final yesterday = WatchlistUtil.yesterdayPnl(
      positionAmount,
      yesterdayChangePercent,
    );
    final total = WatchlistUtil.totalPnl(positionAmount, costAmount);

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
                FundDetailUtil.formatNav(displayNav),
                style: AppTextStyles.metric(fontSize: 36, color: accent),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  FundDetailUtil.formatChangePercent(displayChange),
                  style: AppTextStyles.metricSecondary(fontSize: 18, color: accent),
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
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '持仓金额',
                                style: AppTextStyles.caption(
                                  fontSize: 13,
                                  color: muted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                hasPosition
                                    ? '¥ ${WatchlistUtil.formatAmount(positionAmount!)}'
                                    : '未设置 · 点此填写',
                                style: AppTextStyles.number(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (hasPosition && costAmount != null && costAmount! > 0) ...[
                                const SizedBox(height: 2),
                                Text(
                                  '成本 ¥ ${WatchlistUtil.formatAmount(costAmount!)}',
                                  style: AppTextStyles.caption(
                                    fontSize: 13,
                                    color: muted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Icon(Icons.edit_outlined, size: 20, color: muted),
                      ],
                    ),
                    if (hasPosition) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _PnlCell(
                              label: '当日实时',
                              value: today,
                            ),
                          ),
                          Expanded(
                            child: _PnlCell(
                              label: '昨日收益',
                              value: yesterday,
                            ),
                          ),
                          Expanded(
                            child: _PnlCell(
                              label: '总收益',
                              value: total,
                            ),
                          ),
                        ],
                      ),
                    ],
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
              label: Text('AI · 智者咨金', style: AppTextStyles.title(fontSize: 15)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            FundDetailUtil.metaLine(valuation),
            style: AppTextStyles.number(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PnlCell extends StatelessWidget {
  const _PnlCell({required this.label, required this.value});

  final String label;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final color = value == null
        ? muted
        : MarketColors.of(context).trend(value! >= 0);
    return Column(
      children: [
        Text(label, style: AppTextStyles.caption(fontSize: 13, color: muted)),
        const SizedBox(height: 4),
        Text(
          value == null ? '--' : WatchlistUtil.formatMoney(value!),
          style: AppTextStyles.metricSecondary(fontSize: 16, color: color),
        ),
      ],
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
        Text(
          label,
          style: AppTextStyles.caption(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTextStyles.number(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
