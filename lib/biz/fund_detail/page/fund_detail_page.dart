import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../data/fund_detail_notifier.dart';
import '../widget/fund_metric_row.dart';
import '../widget/nav_line_chart.dart';

class FundDetailPage extends ConsumerStatefulWidget {
  const FundDetailPage({super.key, required this.fund});

  final WatchFund fund;

  @override
  ConsumerState<FundDetailPage> createState() => _FundDetailPageState();
}

class _FundDetailPageState extends ConsumerState<FundDetailPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(fundDetailProvider(widget.fund.code));
    final notifier = ref.read(fundDetailProvider(widget.fund.code).notifier);
    final v = state.valuation;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.fund.name, style: AppTextStyles.title()),
            Text(
              widget.fund.code,
              style: AppTextStyles.code(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '分时估值'),
            Tab(text: '历史净值'),
          ],
        ),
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
              : Column(
                  children: [
                    if (v != null) FundMetricRow(valuation: v),
                    const SizedBox(height: 8),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 16, 16),
                            child: IntradayLineChart(points: state.intraday),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 16, 16),
                            child: NavLineChart(points: state.history),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}
