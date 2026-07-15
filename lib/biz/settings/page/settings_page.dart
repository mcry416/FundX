import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/market_region_provider.dart';
import '../../../common/theme/market_colors.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final region = ref.watch(marketRegionProvider);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(
        title: Text('设置', style: AppTextStyles.title()),
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              '涨跌颜色',
              style: AppTextStyles.caption(color: muted),
            ),
          ),
          _RegionTile(
            title: 'A股习惯',
            subtitle: '红涨绿跌',
            selected: region == MarketRegion.mainlandChina,
            onTap: () => ref
                .read(marketRegionProvider.notifier)
                .setRegion(MarketRegion.mainlandChina),
          ),
          _RegionTile(
            title: '美股习惯',
            subtitle: '绿涨红跌',
            selected: region == MarketRegion.unitedStates,
            onTap: () => ref
                .read(marketRegionProvider.notifier)
                .setRegion(MarketRegion.unitedStates),
          ),
        ],
      ),
    );
  }
}

class _RegionTile extends StatelessWidget {
  const _RegionTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return ListTile(
      title: Text(title, style: AppTextStyles.title()),
      subtitle: Text(subtitle, style: AppTextStyles.caption(color: muted)),
      trailing: selected ? const Icon(Icons.check) : null,
      onTap: onTap,
    );
  }
}
