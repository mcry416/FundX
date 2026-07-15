import '../../common/models/market_index.dart';
import '../../common/util/fund_log.dart';
import '../source/tencent/tencent_index_client.dart';
import '../source/tencent/tencent_index_keys.dart';
import '../source/tencent/tencent_index_mapper.dart';

class MarketIndexRepository {
  MarketIndexRepository(this._client);

  final TencentIndexClient _client;

  Future<List<MarketIndexQuote>> fetchBannerIndices({
    List<TencentIndexKey> keys = kBannerIndexKeys,
  }) async {
    try {
      final raw = await _client.fetchRaw(keys);
      final list = TencentIndexMapper.parseResponse(raw, keys: keys);
      FundLog.i('market indices ok count=${list.length}');
      return list;
    } catch (e, st) {
      FundLog.e('market indices failed', error: e, stack: st);
      rethrow;
    }
  }
}
