import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/fund_models.dart';
import '../services/watchlist_controller.dart';
import '../utils/fund_log.dart';
import '../utils/network_probe.dart';
import '../widgets/add_fund_dialog.dart';
import 'fund_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!mounted) return;
      context.read<WatchlistController>().refreshAll();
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

    final controller = context.read<WatchlistController>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      FundLog.i('UI calling addFund($code)');
      await controller.addFund(code);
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

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<WatchlistController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fund X'),
        actions: [
          IconButton(
            tooltip: '刷新估值',
            onPressed: controller.refreshing ? null : () => controller.refreshAll(),
            icon: controller.refreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addFund,
        child: const Icon(Icons.add),
      ),
      body: !controller.ready
          ? const Center(child: CircularProgressIndicator())
          : controller.funds.isEmpty
              ? _EmptyState(onAdd: _addFund)
              : RefreshIndicator(
                  onRefresh: controller.refreshAll,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
                    itemCount: controller.funds.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final fund = controller.funds[index];
                      return _FundCard(
                        fund: fund,
                        valuation: controller.valuationOf(fund.code),
                        loading: controller.isLoading(fund.code),
                        error: controller.errorOf(fund.code),
                        onOpen: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => FundDetailScreen(fund: fund),
                            ),
                          );
                        },
                        onDelete: () async {
                          await controller.removeFund(fund.code);
                        },
                      );
                    },
                  ),
                ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.show_chart, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            const Text('手动添加基金，查看实时估值与净值走势', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('添加基金'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FundCard extends StatelessWidget {
  const _FundCard({
    required this.fund,
    required this.valuation,
    required this.loading,
    required this.error,
    required this.onOpen,
    required this.onDelete,
  });

  final WatchFund fund;
  final FundValuation? valuation;
  final bool loading;
  final String? error;
  final VoidCallback onOpen;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final v = valuation;
    final up = v?.isUp ?? true;
    final accent = up ? const Color(0xFFE53935) : const Color(0xFF43A047);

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
      child: Card(
        elevation: 0,
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onOpen,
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
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        fund.code,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 4),
                        Text(error!, style: TextStyle(color: Colors.orange.shade800, fontSize: 12)),
                      ] else if (v != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '净值 ${v.nav.toStringAsFixed(4)} · ${v.estimateTime.isEmpty ? v.navDate : v.estimateTime}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        v.estimatedNav.toStringAsFixed(4),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${v.isUp ? '+' : ''}${v.estimatedChangePercent.toStringAsFixed(2)}%',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: accent,
                        ),
                      ),
                    ],
                  )
                else
                  const Text('--'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
