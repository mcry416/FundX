import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/models/market_index.dart';
import '../../../data/providers.dart';

final marketIndexProvider =
    AsyncNotifierProvider<MarketIndexNotifier, List<MarketIndexQuote>>(
  MarketIndexNotifier.new,
);

class MarketIndexNotifier extends AsyncNotifier<List<MarketIndexQuote>> {
  @override
  Future<List<MarketIndexQuote>> build() {
    return ref.read(marketIndexRepositoryProvider).fetchBannerIndices();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(marketIndexRepositoryProvider).fetchBannerIndices(),
    );
  }
}
