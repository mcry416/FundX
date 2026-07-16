import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/models/market_index.dart';
import '../../../common/theme/market_colors.dart';
import '../../../data/providers.dart';
import '../../fund_detail/util/fund_detail_util.dart';
import '../../fund_detail/widget/nav_line_chart.dart';
import '../util/watchlist_util.dart';

/// 点击跑马灯弹出：指数列表切换 + 详细报价 + 分时/历史走势
Future<void> showMarketIndexDetailSheet(
  BuildContext context, {
  required List<MarketIndexQuote> indices,
  String? initialCode,
}) {
  if (indices.isEmpty) return Future.value();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => MarketIndexDetailSheet(
      indices: indices,
      initialCode: initialCode ?? indices.first.code,
    ),
  );
}

class MarketIndexDetailSheet extends ConsumerStatefulWidget {
  const MarketIndexDetailSheet({
    super.key,
    required this.indices,
    required this.initialCode,
  });

  final List<MarketIndexQuote> indices;
  final String initialCode;

  @override
  ConsumerState<MarketIndexDetailSheet> createState() =>
      _MarketIndexDetailSheetState();
}

class _MarketIndexDetailSheetState extends ConsumerState<MarketIndexDetailSheet> {
  late String _selectedCode;
  MarketChartPeriod _period = MarketChartPeriod.intraday;
  List<IntradayPoint> _intraday = const [];
  List<NavPoint> _history = const [];
  bool _chartLoading = false;
  String? _chartError;

  MarketIndexQuote get _quote =>
      widget.indices.firstWhere((e) => e.code == _selectedCode,
          orElse: () => widget.indices.first);

  @override
  void initState() {
    super.initState();
    _selectedCode = widget.initialCode;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadChart());
  }

  Future<void> _loadChart() async {
    final quote = _quote;
    setState(() {
      _chartLoading = true;
      _chartError = null;
    });
    try {
      final repo = ref.read(marketIndexRepositoryProvider);
      if (_period.isIntraday) {
        final pts = await repo.fetchIntraday(quote);
        if (!mounted || _selectedCode != quote.code) return;
        setState(() {
          _intraday = pts;
          _history = const [];
          _chartLoading = false;
        });
      } else {
        final pts = await repo.fetchHistory(quote, _period);
        if (!mounted || _selectedCode != quote.code) return;
        setState(() {
          _history = pts;
          _intraday = const [];
          _chartLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _chartLoading = false;
        _chartError = '走势加载失败';
      });
    }
  }

  void _selectIndex(String code) {
    if (code == _selectedCode) return;
    setState(() {
      _selectedCode = code;
      _period = MarketChartPeriod.intraday;
      _intraday = const [];
      _history = const [];
    });
    _loadChart();
  }

  void _selectPeriod(MarketChartPeriod period) {
    if (period == _period) return;
    setState(() => _period = period);
    _loadChart();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.78;
    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('大盘行情', style: AppTextStyles.title(fontSize: 18)),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: widget.indices.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final item = widget.indices[index];
                final selected = item.code == _selectedCode;
                return ChoiceChip(
                  label: Text(item.name),
                  selected: selected,
                  onSelected: (_) => _selectIndex(item.code),
                  labelStyle: AppTextStyles.caption(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                  selectedColor: Theme.of(context).colorScheme.primary,
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                );
              },
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _QuoteBoard(quote: _quote),
                const SizedBox(height: 16),
                _ChartBlock(
                  quote: _quote,
                  period: _period,
                  intraday: _intraday,
                  history: _history,
                  loading: _chartLoading,
                  error: _chartError,
                  onSelectPeriod: _selectPeriod,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuoteBoard extends StatelessWidget {
  const _QuoteBoard({required this.quote});

  final MarketIndexQuote quote;

  @override
  Widget build(BuildContext context) {
    final market = MarketColors.of(context);
    final accent = market.trend(quote.isUp);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(quote.name, style: AppTextStyles.title(fontSize: 16)),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              quote.price.toStringAsFixed(2),
              style: AppTextStyles.number(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${quote.change >= 0 ? '+' : ''}${quote.change.toStringAsFixed(2)}',
                    style: AppTextStyles.number(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                  Text(
                    WatchlistUtil.formatChangePercent(quote.changePercent),
                    style: AppTextStyles.number(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (quote.updateTime != null) ...[
          const SizedBox(height: 4),
          Text(
            '更新 ${_formatUpdateTime(quote.updateTime!)}',
            style: AppTextStyles.caption(color: muted),
          ),
        ],
        const SizedBox(height: 12),
        _MetricGrid(
          items: [
            _Metric('今开', _fmt(quote.open)),
            _Metric('昨收', _fmt(quote.prevClose)),
            _Metric('最高', _fmt(quote.high)),
            _Metric('最低', _fmt(quote.low)),
            _Metric('成交量', _fmtVol(quote.volume)),
            _Metric('成交额', _fmtAmt(quote.amount, quote.code)),
          ],
        ),
      ],
    );
  }

  static String _fmt(double? v) =>
      v == null ? '--' : v.toStringAsFixed(2);

  static String _fmtVol(double? v) {
    if (v == null) return '--';
    if (v >= 1e8) return '${(v / 1e8).toStringAsFixed(2)}亿';
    if (v >= 1e4) return '${(v / 1e4).toStringAsFixed(2)}万';
    return v.toStringAsFixed(0);
  }

  /// A 股 qt 成交额多为「万元」；美股/港股多为原币绝对额
  static String _fmtAmt(double? v, String code) {
    if (v == null || v <= 0) return '--';
    final isCn = code.startsWith('sh') ||
        code.startsWith('sz') ||
        code.startsWith('bj');
    final yuan = isCn ? v * 1e4 : v;
    // 个别市场字段异常时直接隐藏
    if (yuan > 1e16) return '--';
    if (yuan >= 1e8) return '${(yuan / 1e8).toStringAsFixed(2)}亿';
    if (yuan >= 1e4) return '${(yuan / 1e4).toStringAsFixed(2)}万';
    return yuan.toStringAsFixed(2);
  }

  static String _formatUpdateTime(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 14) {
      return '${digits.substring(0, 4)}-${digits.substring(4, 6)}-${digits.substring(6, 8)} '
          '${digits.substring(8, 10)}:${digits.substring(10, 12)}:${digits.substring(12, 14)}';
    }
    return raw;
  }
}

class _Metric {
  const _Metric(this.label, this.value);
  final String label;
  final String value;
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.items});

  final List<_Metric> items;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisExtent: 48,
        crossAxisSpacing: 8,
        mainAxisSpacing: 4,
      ),
      itemBuilder: (context, i) {
        final m = items[i];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(m.label, style: AppTextStyles.caption(fontSize: 12, color: muted)),
            const SizedBox(height: 2),
            Text(
              m.value,
              style: AppTextStyles.number(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        );
      },
    );
  }
}

class _ChartBlock extends StatelessWidget {
  const _ChartBlock({
    required this.quote,
    required this.period,
    required this.intraday,
    required this.history,
    required this.loading,
    required this.error,
    required this.onSelectPeriod,
  });

  final MarketIndexQuote quote;
  final MarketChartPeriod period;
  final List<IntradayPoint> intraday;
  final List<NavPoint> history;
  final bool loading;
  final String? error;
  final ValueChanged<MarketChartPeriod> onSelectPeriod;

  @override
  Widget build(BuildContext context) {
    final rangeChg = period.isIntraday
        ? (intraday.isEmpty ? null : intraday.last.changePercent)
        : FundDetailUtil.rangeChangePercent(history);
    final accent = rangeChg == null
        ? Theme.of(context).colorScheme.onSurfaceVariant
        : MarketColors.of(context).trendOf(rangeChg);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('走势', style: AppTextStyles.title(fontSize: 15)),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: MarketChartPeriod.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final p = MarketChartPeriod.values[index];
              final selected = p == period;
              return ChoiceChip(
                label: Text(p.label),
                selected: selected,
                onSelected: quote.supportsChart ? (_) => onSelectPeriod(p) : null,
                labelStyle: AppTextStyles.caption(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? Theme.of(context).colorScheme.onPrimary
                      : Theme.of(context).colorScheme.onSurface,
                ),
                selectedColor: Theme.of(context).colorScheme.primary,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
              );
            },
          ),
        ),
        if (rangeChg != null) ...[
          const SizedBox(height: 8),
          Text(
            '区间 ${FundDetailUtil.formatChangePercent(rangeChg)}',
            style: AppTextStyles.number(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
        const SizedBox(height: 8),
        SizedBox(
          height: 220,
          child: _buildChart(context),
        ),
      ],
    );
  }

  Widget _buildChart(BuildContext context) {
    if (!quote.supportsChart) {
      return const Center(child: Text('该指数暂无分时/历史走势'));
    }
    if (loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (error != null) {
      return Center(child: Text(error!));
    }
    if (period.isIntraday) {
      if (intraday.length < 2) {
        return const Center(child: Text('暂无分时数据（非交易时段或接口无点）'));
      }
      return IntradayLineChart(points: intraday);
    }
    if (history.length < 2) {
      return const Center(child: Text('暂无历史走势'));
    }
    return NavLineChart(points: history);
  }
}
