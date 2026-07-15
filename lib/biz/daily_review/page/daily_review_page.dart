import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/theme/market_colors.dart';
import '../../../common/widget/status_illustration.dart';
import '../../watchlist/data/watchlist_notifier.dart';
import '../../watchlist/util/watchlist_util.dart';
import '../widget/daily_pnl_bar_chart.dart';
import '../widget/dollar_fx.dart';

/// 今日回顾：加载转钱 → 喷射金币 + 动画展示今日收益
class DailyReviewPage extends ConsumerStatefulWidget {
  const DailyReviewPage({super.key});

  @override
  ConsumerState<DailyReviewPage> createState() => _DailyReviewPageState();
}

class _DailyReviewPageState extends ConsumerState<DailyReviewPage>
    with SingleTickerProviderStateMixin {
  var _booting = true;
  var _revealContent = false;
  late final AnimationController _countController;
  late final Animation<double> _countT;

  @override
  void initState() {
    super.initState();
    _countController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _countT = CurvedAnimation(parent: _countController, curve: Curves.easeOutCubic);
    Future<void>.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      setState(() {
        _booting = false;
        _revealContent = true;
      });
      _countController.forward();
    });
  }

  @override
  void dispose() {
    _countController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(watchlistProvider);
    final market = MarketColors.of(context);
    final scheme = Theme.of(context).colorScheme;

    final rows = <({String name, String code, double pnl, double? change})>[];
    for (final f in state.funds) {
      final v = state.valuationOf(f.code);
      final pnl = WatchlistUtil.todayRealtimePnl(
        f.positionAmount,
        v?.estimatedChangePercent,
      );
      if (pnl == null) continue;
      rows.add((
        name: f.name,
        code: f.code,
        pnl: pnl,
        change: v?.estimatedChangePercent,
      ));
    }
    rows.sort((a, b) => b.pnl.compareTo(a.pnl));

    final total = state.totalTodayRealtimePnl;
    final isUp = (total ?? 0) >= 0;
    final accent = total == null ? scheme.onSurface : market.trend(isUp);

    return Scaffold(
      appBar: AppBar(
        title: Text('今日回顾', style: AppTextStyles.title()),
      ),
      body: _booting
          ? const DollarLoadingCrowd()
          : Stack(
              children: [
                const Positioned.fill(
                  child: DollarSprayOverlay(),
                ),
                Positioned.fill(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    children: [
                      Text(
                        '今日实时收益',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.caption(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      AnimatedBuilder(
                        animation: _countT,
                        builder: (context, _) {
                          final shown = total == null
                              ? null
                              : total * _countT.value;
                          return Text(
                            shown == null
                                ? '—'
                                : WatchlistUtil.formatMoney(shown),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.metric(
                              fontSize: 40,
                              color: accent,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 6),
                      Text(
                        total == null
                            ? '尚未设置持仓金额，无法估算今日收益'
                            : '基于自选持仓 × 当日估值涨跌幅',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.caption(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 28),
                      if (rows.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Column(
                            children: [
                              StatusIllustration(
                                kind: StatusIllustrationKind.empty,
                                width: 140,
                              ),
                              SizedBox(height: 12),
                              Text('去自选里为基金填写持仓金额后回来看看'),
                            ],
                          ),
                        )
                      else ...[
                        Text('收益贡献', style: AppTextStyles.title()),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 240,
                          child: Material(
                            color: scheme.surfaceContainerHighest
                                .withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(8, 16, 12, 8),
                              child: DailyPnlBarChart(
                                play: _revealContent,
                                items: [
                                  for (final r in rows.take(8))
                                    DailyPnlBarItem(label: r.name, pnl: r.pnl),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text('明细', style: AppTextStyles.title()),
                        const SizedBox(height: 8),
                        for (var i = 0; i < rows.length; i++)
                          _PnlRow(
                            index: i,
                            name: rows[i].name,
                            code: rows[i].code,
                            pnl: rows[i].pnl,
                            change: rows[i].change,
                            play: _revealContent,
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _PnlRow extends StatefulWidget {
  const _PnlRow({
    required this.index,
    required this.name,
    required this.code,
    required this.pnl,
    required this.change,
    required this.play,
  });

  final int index;
  final String name;
  final String code;
  final double pnl;
  final double? change;
  final bool play;

  @override
  State<_PnlRow> createState() => _PnlRowState();
}

class _PnlRowState extends State<_PnlRow> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _c, curve: Curves.easeOut);
    if (widget.play) {
      Future<void>.delayed(Duration(milliseconds: 120 + widget.index * 70), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void didUpdateWidget(covariant _PnlRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.play && !oldWidget.play) {
      Future<void>.delayed(Duration(milliseconds: 120 + widget.index * 70), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final market = MarketColors.of(context);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final accent = market.trend(widget.pnl >= 0);

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            widget.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.title(fontSize: 14),
          ),
          subtitle: Text(
            '${widget.code}'
            '${widget.change == null ? '' : ' · ${WatchlistUtil.formatChangePercent(widget.change!)}'}',
            style: AppTextStyles.caption(color: muted),
          ),
          trailing: Text(
            WatchlistUtil.formatMoney(widget.pnl),
            style: AppTextStyles.metric(fontSize: 16, color: accent),
          ),
        ),
      ),
    );
  }
}
