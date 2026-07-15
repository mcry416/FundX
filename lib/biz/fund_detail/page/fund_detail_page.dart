import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/theme/market_colors.dart';
import '../data/fund_detail_notifier.dart';
import '../widget/fund_chart_section.dart';
import '../widget/fund_holdings_section.dart';
import '../widget/fund_quote_board.dart';

class FundDetailPage extends ConsumerWidget {
  const FundDetailPage({super.key, required this.fund});

  final WatchFund fund;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(fundDetailProvider(fund.code));
    final notifier = ref.read(fundDetailProvider(fund.code).notifier);
    final market = MarketColors.of(context);
    final isUp = state.valuation?.isUp ?? true;
    final barColor = state.valuation == null ? null : market.trend(isUp);
    final onBar = barColor == null ? null : market.onTrend;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: barColor,
        foregroundColor: onBar,
        systemOverlayStyle:
            barColor == null ? null : SystemUiOverlayStyle.light,
        iconTheme: onBar == null ? null : IconThemeData(color: onBar),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              fund.name,
              style: AppTextStyles.title(color: onBar),
            ),
            Text(
              fund.code,
              style: AppTextStyles.code(
                fontSize: 12,
                color: onBar?.withValues(alpha: 0.85) ??
                    Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: state.loading ? null : notifier.load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: state.loading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(state.error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(onPressed: notifier.load, child: const Text('重试')),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: notifier.load,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      if (state.valuation != null)
                        SliverToBoxAdapter(
                          child: FundQuoteBoard(valuation: state.valuation!),
                        ),
                      SliverToBoxAdapter(
                        child: FundChartSection(
                          fund: fund,
                          period: state.period,
                          intraday: state.intraday,
                          navPoints: state.activeNavPoints,
                          chartLoading: state.chartLoading,
                          onSelectPeriod: notifier.selectPeriod,
                        ),
                      ),
                      if (state.holdings.isNotEmpty) ...[
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: FundHoldingsHeaderDelegate(
                            reportDate: state.holdings.reportDate,
                            count: state.holdings.items.length,
                          ),
                        ),
                        SliverList.separated(
                          itemCount: state.holdings.items.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            return FundHoldingTile(
                              holding: state.holdings.items[index],
                            );
                          },
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                      ],
                    ],
                  ),
                ),
    );
  }
}
