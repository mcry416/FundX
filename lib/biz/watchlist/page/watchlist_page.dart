import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/theme/market_colors.dart';
import '../../../common/util/fund_log.dart';
import '../../../common/util/network_probe.dart';
import '../../fund_detail/page/fund_detail_page.dart';
import '../data/market_index_notifier.dart';
import '../data/watchlist_notifier.dart';
import '../util/watchlist_util.dart';
import '../widget/add_fund_dialog.dart';
import '../widget/fund_card.dart';
import '../widget/market_index_marquee.dart';
import '../widget/watchlist_empty.dart';

class WatchlistPage extends ConsumerStatefulWidget {
  const WatchlistPage({super.key, this.onOpenDrawer});

  final VoidCallback? onOpenDrawer;

  @override
  ConsumerState<WatchlistPage> createState() => _WatchlistPageState();
}

class _WatchlistPageState extends ConsumerState<WatchlistPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!mounted) return;
      ref.read(watchlistProvider.notifier).refreshAll();
      ref.read(marketIndexProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _addFund() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const AddFundDialog(),
    );
    FundLog.i('UI add dialog result=$code');
    if (code == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      FundLog.i('UI calling addFund($code)');
      await ref.read(watchlistProvider.notifier).addFund(code);
      if (mounted) Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text('已添加 $code')));
      FundLog.i('UI addFund done $code');
    } catch (e, st) {
      FundLog.e('UI addFund catch', error: e, stack: st);
      await NetworkProbe().run(reason: 'after_add_failed');
      if (mounted) Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text('添加失败: $e'),
          duration: const Duration(seconds: 8),
        ),
      );
    }
  }

  Future<void> _pickSort() async {
    final current = ref.read(watchlistProvider).sort;
    final picked = await showModalBottomSheet<WatchlistSort>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('排序方式', style: AppTextStyles.title()),
                ),
              ),
              for (final s in WatchlistSort.values)
                ListTile(
                  title: Text(s.label),
                  trailing: s == current ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(ctx, s),
                ),
            ],
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    await ref.read(watchlistProvider.notifier).setSort(picked);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(watchlistProvider);
    final notifier = ref.read(watchlistProvider.notifier);
    final visible = state.visibleFunds;
    final todaySum = state.totalTodayRealtimePnl;
    final yesterdaySum = state.totalYesterdayPnl;
    final totalSum = state.totalPnlSum;
    final market = MarketColors.of(context);
    final showProfitHeader = state.displayMode == WatchlistDisplayMode.profit &&
        (todaySum != null || yesterdaySum != null || totalSum != null);

    return Scaffold(
      appBar: AppBar(
        leading: widget.onOpenDrawer == null
            ? null
            : IconButton(
                tooltip: '菜单',
                icon: const Icon(Icons.menu),
                onPressed: widget.onOpenDrawer,
              ),
        title: Text(
          'Fund X',
          style: AppTextStyles.number(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        actions: [
          PopupMenuButton<WatchlistDisplayMode>(
            tooltip: '展示模式',
            initialValue: state.displayMode,
            onSelected: notifier.setDisplayMode,
            itemBuilder: (_) => [
              for (final mode in WatchlistDisplayMode.values)
                PopupMenuItem(
                  value: mode,
                  child: Row(
                    children: [
                      Icon(
                        mode == WatchlistDisplayMode.nav
                            ? Icons.show_chart
                            : Icons.account_balance_wallet_outlined,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(mode.label),
                      if (mode == state.displayMode) ...[
                        const Spacer(),
                        const Icon(Icons.check, size: 18),
                      ],
                    ],
                  ),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Icon(
                    state.displayMode == WatchlistDisplayMode.nav
                        ? Icons.show_chart
                        : Icons.account_balance_wallet_outlined,
                    size: 20,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    state.displayMode == WatchlistDisplayMode.nav ? '净值' : '收益',
                    style: AppTextStyles.caption(),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: '排序',
            onPressed: state.funds.isEmpty ? null : _pickSort,
            icon: const Icon(Icons.sort),
          ),
          IconButton(
            tooltip: '刷新估值',
            onPressed: state.refreshing
                ? null
                : () {
                    notifier.refreshAll();
                    ref.read(marketIndexProvider.notifier).refresh();
                  },
            icon: state.refreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
        bottom: const MarketIndexMarqueeBar(),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addFund,
        child: const Icon(Icons.add),
      ),
      body: !state.ready
          ? const Center(child: CircularProgressIndicator())
          : state.funds.isEmpty
              ? WatchlistEmpty(onAdd: _addFund)
              : RefreshIndicator(
                  onRefresh: () async {
                    await Future.wait([
                      notifier.refreshAll(),
                      ref.read(marketIndexProvider.notifier).refresh(),
                    ]);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
                    itemCount: visible.length + (showProfitHeader ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      if (showProfitHeader && index == 0) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withValues(alpha: 0.5),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _SumCell(label: '当日实时', value: todaySum, market: market),
                              ),
                              Expanded(
                                child: _SumCell(label: '昨日收益', value: yesterdaySum, market: market),
                              ),
                              Expanded(
                                child: _SumCell(label: '总收益', value: totalSum, market: market),
                              ),
                            ],
                          ),
                        );
                      }
                      final fundIndex = showProfitHeader ? index - 1 : index;
                      final fund = visible[fundIndex];
                      return FundCard(
                        fund: fund,
                        valuation: state.valuationOf(fund.code),
                        loading: state.isLoading(fund.code),
                        error: state.errorOf(fund.code),
                        displayMode: state.displayMode,
                        yesterdayChangePercent: state.yesterdayChangeOf(fund.code),
                        onOpen: () {
                          final list = List<WatchFund>.from(visible);
                          final i = list.indexWhere((f) => f.code == fund.code);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => FundDetailPage(
                                funds: list,
                                initialIndex: i < 0 ? 0 : i,
                              ),
                            ),
                          );
                        },
                        onDelete: () => notifier.removeFund(fund.code),
                      );
                    },
                  ),
                ),
    );
  }
}

class _SumCell extends StatelessWidget {
  const _SumCell({
    required this.label,
    required this.value,
    required this.market,
  });

  final String label;
  final double? value;
  final MarketColors market;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final accent = value == null ? muted : market.trend(value! >= 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption(fontSize: 13)),
        const SizedBox(height: 4),
        Text(
          value == null ? '—' : WatchlistUtil.formatMoney(value!),
          style: AppTextStyles.metric(color: accent, fontSize: 17),
        ),
      ],
    );
  }
}
