import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../common/theme/market_colors.dart';

/// 默认中国大陆习惯；后续可在设置里切换美国
class MarketRegionNotifier extends Notifier<MarketRegion> {
  @override
  MarketRegion build() => MarketRegion.mainlandChina;

  void setRegion(MarketRegion region) => state = region;

  void toggle() {
    state = state == MarketRegion.mainlandChina
        ? MarketRegion.unitedStates
        : MarketRegion.mainlandChina;
  }
}

final marketRegionProvider =
    NotifierProvider<MarketRegionNotifier, MarketRegion>(MarketRegionNotifier.new);
