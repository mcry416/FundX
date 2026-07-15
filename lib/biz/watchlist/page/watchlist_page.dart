import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/util/fund_log.dart';
import '../../../common/util/network_probe.dart';
import '../../fund_detail/page/fund_detail_page.dart';
import '../data/watchlist_notifier.dart';
import '../widget/add_fund_dialog.dart';
import '../widget/fund_card.dart';
import '../widget/watchlist_empty.dart';

class WatchlistPage extends ConsumerStatefulWidget {
  const WatchlistPage({super.key});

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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(watchlistProvider);
    final notifier = ref.read(watchlistProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text('Fund X', style: AppTextStyles.number(fontSize: 18, fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            tooltip: '刷新估值',
            onPressed: state.refreshing ? null : notifier.refreshAll,
            icon: state.refreshing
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
      body: !state.ready
          ? const Center(child: CircularProgressIndicator())
          : state.funds.isEmpty
              ? WatchlistEmpty(onAdd: _addFund)
              : RefreshIndicator(
                  onRefresh: notifier.refreshAll,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
                    itemCount: state.funds.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final fund = state.funds[index];
                      return FundCard(
                        fund: fund,
                        valuation: state.valuationOf(fund.code),
                        loading: state.isLoading(fund.code),
                        error: state.errorOf(fund.code),
                        onOpen: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => FundDetailPage(fund: fund),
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
