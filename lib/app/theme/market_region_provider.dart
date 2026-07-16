import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../common/theme/market_colors.dart';
import '../prefs/app_prefs_service.dart';
import '../prefs/deepseek_api_key_provider.dart';

/// 默认中国大陆习惯；设置页切换并持久化
class MarketRegionNotifier extends Notifier<MarketRegion> {
  @override
  MarketRegion build() {
    Future.microtask(_hydrate);
    return MarketRegion.mainlandChina;
  }

  AppPrefsService get _prefs => ref.read(appPrefsServiceProvider);

  Future<void> _hydrate() async {
    try {
      final id = await _prefs.loadMarketRegion();
      final region = _fromId(id);
      if (state != region) state = region;
    } catch (_) {
      // 保持默认
    }
  }

  Future<void> setRegion(MarketRegion region) async {
    if (state == region) return;
    state = region;
    try {
      await _prefs.saveMarketRegion(region.name);
    } catch (_) {
      // 内存态已切换，持久化失败不回滚
    }
  }

  Future<void> toggle() async {
    await setRegion(
      state == MarketRegion.mainlandChina
          ? MarketRegion.unitedStates
          : MarketRegion.mainlandChina,
    );
  }

  static MarketRegion _fromId(String? id) {
    if (id == null || id.isEmpty) return MarketRegion.mainlandChina;
    return MarketRegion.values.firstWhere(
      (e) => e.name == id,
      orElse: () => MarketRegion.mainlandChina,
    );
  }
}

final marketRegionProvider =
    NotifierProvider<MarketRegionNotifier, MarketRegion>(MarketRegionNotifier.new);
