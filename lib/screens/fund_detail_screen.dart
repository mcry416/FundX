import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/fund_models.dart';
import '../services/fund_api.dart';
import '../services/watchlist_controller.dart';
import '../widgets/nav_line_chart.dart';

class FundDetailScreen extends StatefulWidget {
  const FundDetailScreen({super.key, required this.fund});

  final WatchFund fund;

  @override
  State<FundDetailScreen> createState() => _FundDetailScreenState();
}

class _FundDetailScreenState extends State<FundDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  FundValuation? _valuation;
  List<NavPoint> _history = const [];
  List<IntradayPoint> _intraday = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final api = context.read<WatchlistController>().api;
    try {
      final results = await Future.wait([
        api.fetchValuation(widget.fund.code),
        api.fetchNavHistory(widget.fund.code),
        api.fetchIntraday(widget.fund.code),
      ]);
      if (!mounted) return;
      setState(() {
        _valuation = results[0] as FundValuation;
        _history = results[1] as List<NavPoint>;
        _intraday = results[2] as List<IntradayPoint>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is FundApiException ? e.message : e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = _valuation;
    final up = v?.isUp ?? true;
    final accent = up ? const Color(0xFFE53935) : const Color(0xFF43A047);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.fund.name, style: const TextStyle(fontSize: 16)),
            Text(
              widget.fund.code,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '分时估值'),
            Tab(text: '历史净值'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(onPressed: _load, child: const Text('重试')),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    if (v != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: _metric('估算净值', v.estimatedNav.toStringAsFixed(4), accent),
                            ),
                            Expanded(
                              child: _metric(
                                '估算涨跌',
                                '${v.isUp ? '+' : ''}${v.estimatedChangePercent.toStringAsFixed(2)}%',
                                accent,
                              ),
                            ),
                            Expanded(
                              child: _metric('单位净值', v.nav.toStringAsFixed(4), null),
                            ),
                          ],
                        ),
                      ),
                    if (v != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '估值时间 ${v.estimateTime.isEmpty ? '--' : v.estimateTime} · 净值日 ${v.navDate}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 16, 16),
                            child: IntradayLineChart(points: _intraday),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 16, 16),
                            child: NavLineChart(points: _history),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _metric(String label, String value, Color? color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
