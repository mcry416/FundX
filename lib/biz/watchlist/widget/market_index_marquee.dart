import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/market_index.dart';
import '../../../common/theme/market_colors.dart';
import '../data/market_index_notifier.dart';
import '../util/watchlist_util.dart';
import 'market_index_detail_sheet.dart';

/// AppBar 下方跑马灯：横向无缝滚动展示大盘指数
class MarketIndexMarqueeBar extends ConsumerWidget
    implements PreferredSizeWidget {
  const MarketIndexMarqueeBar({super.key});

  static const double barHeight = 36;

  @override
  Size get preferredSize => const Size.fromHeight(barHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(marketIndexProvider);
    final bg = Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.55);

    return Material(
      color: bg,
      child: SizedBox(
        height: barHeight,
        width: double.infinity,
        child: async.when(
          loading: () => const _BarHint(text: '加载大盘指数…'),
          error: (_, _) => GestureDetector(
            onTap: () => ref.read(marketIndexProvider.notifier).refresh(),
            child: const _BarHint(text: '大盘加载失败，点此重试'),
          ),
          data: (list) {
            if (list.isEmpty) {
              return const _BarHint(text: '暂无大盘数据');
            }
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showMarketIndexDetailSheet(context, indices: list),
              child: _MarqueeStrip(items: list),
            );
          },
        ),
      ),
    );
  }
}

class _BarHint extends StatelessWidget {
  const _BarHint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        text,
        style: AppTextStyles.caption(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _MarqueeStrip extends StatefulWidget {
  const _MarqueeStrip({required this.items});

  final List<MarketIndexQuote> items;

  @override
  State<_MarqueeStrip> createState() => _MarqueeStripState();
}

class _MarqueeStripState extends State<_MarqueeStrip> {
  final _controller = ScrollController();
  Timer? _timer;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loop());
  }

  @override
  void didUpdateWidget(covariant _MarqueeStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _restartSoon();
    }
  }

  void _restartSoon() {
    _timer?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loop());
  }

  Future<void> _loop() async {
    if (!mounted || _running) return;
    _running = true;
    try {
      while (mounted) {
        if (!_controller.hasClients) {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          continue;
        }
        final max = _controller.position.maxScrollExtent;
        if (max <= 0) {
          await Future<void>.delayed(const Duration(milliseconds: 800));
          continue;
        }
        // 内容复制两份，滚到一半后跳回，形成无缝循环
        final half = max / 2;
        final seconds = (half / 42).clamp(12.0, 48.0);
        await _controller.animateTo(
          half,
          duration: Duration(milliseconds: (seconds * 1000).round()),
          curve: Curves.linear,
        );
        if (!mounted || !_controller.hasClients) break;
        _controller.jumpTo(0);
      }
    } finally {
      _running = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final market = MarketColors.of(context);
    // 复制两份用于无缝滚动
    final loop = [...widget.items, ...widget.items];
    return ListView.separated(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: loop.length,
      separatorBuilder: (_, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Center(
          child: Text(
            '·',
            style: AppTextStyles.caption(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
      itemBuilder: (context, index) {
        final item = loop[index];
        final accent = market.trend(item.isUp);
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.name, style: AppTextStyles.caption(fontSize: 13)),
              const SizedBox(width: 6),
              Text(
                item.price.toStringAsFixed(2),
                style: AppTextStyles.number(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 6),
              Text(
                WatchlistUtil.formatChangePercent(item.changePercent),
                style: AppTextStyles.number(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
