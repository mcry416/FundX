import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../data/fund_detail_state.dart';

/// 详情页吸顶 Tab：持仓明细 | 新闻
class FundDetailTabsHeaderDelegate extends SliverPersistentHeaderDelegate {
  FundDetailTabsHeaderDelegate({
    required this.tab,
    required this.onSelect,
    required this.holdingsCount,
    required this.newsCount,
    this.reportDate,
  });

  final FundDetailBottomTab tab;
  final ValueChanged<FundDetailBottomTab> onSelect;
  final int holdingsCount;
  final int newsCount;
  final String? reportDate;

  @override
  double get minExtent => 48;

  @override
  double get maxExtent => 48;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final bg = Theme.of(context).colorScheme.surfaceContainerHighest;
    final scheme = Theme.of(context).colorScheme;

    return Material(
      elevation: overlapsContent || shrinkOffset > 0 ? 1 : 0,
      color: bg,
      child: SizedBox(
        height: maxExtent,
        child: Row(
          children: [
            Expanded(
              child: _Tab(
                label: holdingsCount > 0 ? '持仓明细 ($holdingsCount)' : '持仓明细',
                selected: tab == FundDetailBottomTab.holdings,
                onTap: () => onSelect(FundDetailBottomTab.holdings),
                selectedColor: scheme.primary,
              ),
            ),
            Expanded(
              child: _Tab(
                label: newsCount > 0 ? '新闻 ($newsCount)' : '新闻',
                selected: tab == FundDetailBottomTab.news,
                onTap: () => onSelect(FundDetailBottomTab.news),
                selectedColor: scheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant FundDetailTabsHeaderDelegate oldDelegate) {
    return oldDelegate.tab != tab ||
        oldDelegate.holdingsCount != holdingsCount ||
        oldDelegate.newsCount != newsCount ||
        oldDelegate.reportDate != reportDate;
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.selectedColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color selectedColor;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: Text(
                label,
                style: AppTextStyles.title(
                  fontSize: 15,
                  color: selected ? selectedColor : muted,
                ),
              ),
            ),
          ),
          Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 24),
            color: selected ? selectedColor : Colors.transparent,
          ),
        ],
      ),
    );
  }
}
