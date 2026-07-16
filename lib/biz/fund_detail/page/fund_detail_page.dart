import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/theme/market_colors.dart';
import '../../../common/widget/status_illustration.dart';
import '../../ai_chat/page/ai_chat_page.dart';
import '../../news/widget/fund_news_list.dart';
import '../../watchlist/data/watchlist_notifier.dart';
import '../../watchlist/widget/position_edit_dialog.dart';
import '../data/fund_detail_notifier.dart';
import '../data/fund_detail_state.dart';
import '../widget/fund_chart_section.dart';
import '../widget/fund_detail_tabs_header.dart';
import '../widget/fund_holdings_section.dart';
import '../widget/fund_quote_board.dart';

class FundDetailPage extends ConsumerStatefulWidget {
  const FundDetailPage({super.key, required this.fund});

  final WatchFund fund;

  @override
  ConsumerState<FundDetailPage> createState() => _FundDetailPageState();
}

class _FundDetailPageState extends ConsumerState<FundDetailPage> {
  /// 图表滑动预览；null 表示展示最新估值
  NavPoint? _scrubPoint;

  /// 进页第一帧只画报价板，下一帧再挂图表/列表，摊薄布局压力
  var _mountHeavy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _mountHeavy = true);
    });
  }

  Future<void> _editPosition(BuildContext context, WatchFund current) async {
    final result = await showPositionEditDialog(
      context: context,
      fundName: current.name,
      initialPositionAmount: current.positionAmount,
      initialCostAmount: current.costAmount,
    );
    if (result == null) return;
    if (result.action == PositionEditAction.cleared) {
      await ref.read(watchlistProvider.notifier).updatePosition(
            current.code,
            clear: true,
          );
      return;
    }
    await ref.read(watchlistProvider.notifier).updatePosition(
          current.code,
          positionAmount: result.positionAmount,
          costAmount: result.costAmount,
        );
  }

  void _openAiChat(BuildContext context, WatchFund current, FundValuation? valuation) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AiChatPage(
          focusFund: current,
          focusValuation: valuation,
        ),
      ),
    );
  }

  void _onScrub(NavPoint? point) {
    if (_scrubPoint?.value == point?.value &&
        _scrubPoint?.changePercent == point?.changePercent &&
        _scrubPoint?.date == point?.date) {
      return;
    }
    setState(() => _scrubPoint = point);
  }

  @override
  Widget build(BuildContext context) {
    final fund = widget.fund;
    final state = ref.watch(fundDetailProvider(fund.code));
    final notifier = ref.read(fundDetailProvider(fund.code).notifier);
    final watchFund = ref.watch(
      watchlistProvider.select((s) => s.fundOf(fund.code) ?? fund),
    );
    final market = MarketColors.of(context);

    final scrub = _scrubPoint;
    final trendPct = scrub?.changePercent ?? state.valuation?.estimatedChangePercent;
    final isUp = trendPct == null ? true : trendPct >= 0;
    final barColor = state.valuation == null && scrub == null
        ? null
        : market.trend(isUp);
    final onBar = barColor == null ? null : market.onTrend;

    ref.listen(fundDetailProvider(fund.code).select((s) => s.period), (_, _) {
      if (_scrubPoint != null) {
        setState(() => _scrubPoint = null);
      }
    });

    final showShell = state.valuation != null;
    final showFullScreenLoading = state.loading && !showShell;
    final showFullScreenError = state.error != null && !showShell;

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
              watchFund.name,
              style: AppTextStyles.title(fontSize: 17, color: onBar),
            ),
            Text(
              watchFund.code,
              style: AppTextStyles.code(
                fontSize: 13,
                color: onBar?.withValues(alpha: 0.85) ??
                    Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'AI · 智者咨金',
            onPressed: () => _openAiChat(context, watchFund, state.valuation),
            icon: const Icon(Icons.auto_awesome),
          ),
          IconButton(
            onPressed: state.loading && !showShell
                ? null
                : () => notifier.load(isRefresh: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: showFullScreenLoading
          ? const Center(child: CircularProgressIndicator())
          : showFullScreenError
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const StatusIllustration(kind: StatusIllustrationKind.error),
                        const SizedBox(height: 16),
                        Text(state.error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => notifier.load(isRefresh: true),
                          child: const Text('重试'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => notifier.load(isRefresh: true),
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      if (state.valuation != null)
                        SliverToBoxAdapter(
                          child: RepaintBoundary(
                            child: FundQuoteBoard(
                              valuation: state.valuation!,
                              positionAmount: watchFund.positionAmount,
                              costAmount: watchFund.costAmount,
                              yesterdayChangePercent:
                                  state.yesterdayChangePercent ??
                                      ref
                                          .watch(watchlistProvider)
                                          .yesterdayChangeOf(watchFund.code),
                              scrubNav: scrub?.value,
                              scrubChangePercent: scrub?.changePercent,
                              onEditPosition: () =>
                                  _editPosition(context, watchFund),
                              onOpenAiChat: () => _openAiChat(
                                context,
                                watchFund,
                                state.valuation,
                              ),
                            ),
                          ),
                        ),
                      if (_mountHeavy) ...[
                        SliverToBoxAdapter(
                          child: RepaintBoundary(
                            child: FundChartSection(
                              fund: watchFund,
                              period: state.period,
                              intraday: state.intraday,
                              navPoints: state.activeNavPoints,
                              chartLoading: state.chartLoading,
                              onSelectPeriod: notifier.selectPeriod,
                              onScrub: _onScrub,
                            ),
                          ),
                        ),
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: FundDetailTabsHeaderDelegate(
                            tab: state.bottomTab,
                            onSelect: notifier.selectBottomTab,
                            holdingsCount: state.holdings.items.length,
                            newsCount: state.news.length,
                            reportDate: state.holdings.reportDate,
                          ),
                        ),
                        if (state.bottomTab == FundDetailBottomTab.holdings)
                          ..._holdingsSlivers(state)
                        else
                          SliverToBoxAdapter(
                            child: FundNewsList(
                              items: state.news,
                              loading: state.newsLoading,
                              error: state.newsError,
                              onRetry: notifier.loadNews,
                            ),
                          ),
                      ] else
                        const SliverToBoxAdapter(
                          child: SizedBox(
                            height: 220,
                            child: Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }

  List<Widget> _holdingsSlivers(FundDetailState state) {
    if (state.holdingsLoading && state.holdings.isEmpty) {
      return [
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        ),
      ];
    }
    if (state.holdings.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                const StatusIllustration(
                  kind: StatusIllustrationKind.empty,
                  width: 140,
                ),
                const SizedBox(height: 12),
                Text(
                  '暂无持仓明细',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption(),
                ),
              ],
            ),
          ),
        ),
      ];
    }
    return [
      if (state.holdings.reportDate != null &&
          state.holdings.reportDate!.isNotEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Text(
              '截至 ${state.holdings.reportDate}',
              style: AppTextStyles.caption(),
            ),
          ),
        ),
      SliverList.separated(
        itemCount: state.holdings.items.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          return FundHoldingTile(holding: state.holdings.items[index]);
        },
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 24)),
    ];
  }
}
