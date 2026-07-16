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
import '../data/watchlist_state.dart';
import '../util/watchlist_util.dart';
import '../widget/fund_card.dart';
import '../widget/market_index_marquee.dart';
import '../widget/watch_group_bar.dart';
import '../widget/watchlist_empty.dart';
import 'add_fund_page.dart';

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
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const AddFundPage()),
    );
    FundLog.i('UI add page result=$code');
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
                  subtitle: s == WatchlistSort.manual
                      ? const Text('可拖拽左侧手柄调整顺序')
                      : null,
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

  Future<String?> _promptName({
    required String title,
    String? initial,
  }) async {
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _GroupNameDialog(title: title, initial: initial),
    );
    if (result == null || result.isEmpty) return null;
    return result;
  }

  Future<void> _createGroup() async {
    final name = await _promptName(title: '新建分组');
    if (name == null || !mounted) return;
    try {
      await ref.read(watchlistProvider.notifier).createGroup(name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _renameGroup(WatchGroup group) async {
    final name = await _promptName(title: '重命名分组', initial: group.name);
    if (name == null || !mounted) return;
    try {
      await ref.read(watchlistProvider.notifier).renameGroup(group.id, name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _deleteGroup(WatchGroup group) async {
    final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('删除分组'),
            content: Text('删除「${group.name}」？组内基金将移回「默认」。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('删除'),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !mounted) return;
    try {
      await ref.read(watchlistProvider.notifier).deleteGroup(group.id);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _moveFund(WatchFund fund) async {
    final state = ref.read(watchlistProvider);
    final picked = await showModalBottomSheet<String>(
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
                  child: Text(
                    '移动 ${fund.name}',
                    style: AppTextStyles.title(),
                  ),
                ),
              ),
              for (final g in state.groups)
                ListTile(
                  title: Text(g.name),
                  trailing: fund.groupId == g.id ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(ctx, g.id),
                ),
            ],
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    await ref.read(watchlistProvider.notifier).moveFundToGroup(fund.code, picked);
  }

  Widget _profitHeader({
    required double? todaySum,
    required double? yesterdaySum,
    required double? totalSum,
    required MarketColors market,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Container(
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
      ),
    );
  }

  Widget _fundTile({
    required int index,
    required WatchFund fund,
    required WatchlistState state,
    required bool canReorder,
  }) {
    final notifier = ref.read(watchlistProvider.notifier);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: FundCard(
        fund: fund,
        valuation: state.valuationOf(fund.code),
        loading: state.isLoading(fund.code),
        error: state.errorOf(fund.code),
        displayMode: state.displayMode,
        yesterdayChangePercent: state.yesterdayChangeOf(fund.code),
        dragHandle: canReorder
            ? ReorderableDragStartListener(
                index: index,
                child: Icon(
                  Icons.drag_handle,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              )
            : null,
        onMoveToGroup: state.groups.length > 1 ? () => _moveFund(fund) : null,
        onOpen: () {
          final list = List<WatchFund>.from(state.visibleFunds);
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
      ),
    );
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
    final canReorder = state.canReorder;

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
              : Column(
                  children: [
                    WatchGroupBar(
                      groups: state.groups,
                      selectedGroupId: state.selectedGroupId,
                      onSelect: notifier.selectGroup,
                      onAdd: _createGroup,
                      onRename: _renameGroup,
                      onDelete: _deleteGroup,
                    ),
                    if (showProfitHeader)
                      _profitHeader(
                        todaySum: todaySum,
                        yesterdaySum: yesterdaySum,
                        totalSum: totalSum,
                        market: market,
                      ),
                    Expanded(
                      child: visible.isEmpty
                          ? Center(
                              child: Text(
                                '该分组暂无基金',
                                style: AppTextStyles.caption(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: () async {
                                await Future.wait([
                                  notifier.refreshAll(),
                                  ref.read(marketIndexProvider.notifier).refresh(),
                                ]);
                              },
                              child: canReorder
                                  ? ReorderableListView.builder(
                                      padding: const EdgeInsets.fromLTRB(0, 0, 0, 88),
                                      buildDefaultDragHandles: false,
                                      itemCount: visible.length,
                                      onReorder: (oldIndex, newIndex) {
                                        notifier.reorderVisible(oldIndex, newIndex);
                                      },
                                      proxyDecorator: (child, index, animation) {
                                        return Material(
                                          elevation: 4,
                                          borderRadius: BorderRadius.circular(12),
                                          child: child,
                                        );
                                      },
                                      itemBuilder: (context, index) {
                                        final fund = visible[index];
                                        return Padding(
                                          key: ValueKey('reorder_${fund.code}'),
                                          padding: const EdgeInsets.only(bottom: 8),
                                          child: _fundTile(
                                            index: index,
                                            fund: fund,
                                            state: state,
                                            canReorder: true,
                                          ),
                                        );
                                      },
                                    )
                                  : ListView.separated(
                                      padding: const EdgeInsets.fromLTRB(0, 0, 0, 88),
                                      itemCount: visible.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(height: 8),
                                      itemBuilder: (context, index) {
                                        final fund = visible[index];
                                        return _fundTile(
                                          index: index,
                                          fund: fund,
                                          state: state,
                                          canReorder: false,
                                        );
                                      },
                                    ),
                            ),
                    ),
                  ],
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

/// 分组命名弹窗：自行管理 TextEditingController，避免关窗动画期间 controller 已 dispose
class _GroupNameDialog extends StatefulWidget {
  const _GroupNameDialog({required this.title, this.initial});

  final String title;
  final String? initial;

  @override
  State<_GroupNameDialog> createState() => _GroupNameDialogState();
}

class _GroupNameDialogState extends State<_GroupNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: '分组名称',
          hintText: '如 核心持仓',
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('确定'),
        ),
      ],
    );
  }
}
