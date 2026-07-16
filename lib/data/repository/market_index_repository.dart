import '../../common/models/fund_models.dart';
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

  /// 当日分时点；全球指数或接口失败时返回空列表
  Future<List<IntradayPoint>> fetchIntraday(MarketIndexQuote quote) async {
    if (!quote.supportsChart) return const [];
    try {
      final root = await _client.fetchMinute(quote.code);
      final data = root['data'];
      if (data is! Map) return const [];
      final node = data[quote.code];
      if (node is! Map) return const [];
      final minute = node['data'];
      if (minute is! Map) return const [];
      final rows = minute['data'];
      if (rows is! List) return const [];

      var prevClose = quote.prevClose ?? 0;
      if (prevClose <= 0) {
        final qt = node['qt'];
        if (qt is Map) {
          final arr = qt[quote.code];
          if (arr is List && arr.length > 4) {
            prevClose = double.tryParse(arr[4]?.toString() ?? '') ?? 0;
          }
        }
      }
      final points = TencentIndexMapper.parseMinutePoints(
        rows,
        prevClose: prevClose,
      );
      FundLog.i('market minute ${quote.code} points=${points.length}');
      return points;
    } catch (e, st) {
      FundLog.e('market minute failed ${quote.code}', error: e, stack: st);
      return const [];
    }
  }

  /// 日 K 收盘点；[period] 决定拉取条数
  Future<List<NavPoint>> fetchHistory(
    MarketIndexQuote quote,
    MarketChartPeriod period,
  ) async {
    if (!quote.supportsChart || period.isIntraday) return const [];
    final count = switch (period) {
      MarketChartPeriod.month1 => 30,
      MarketChartPeriod.month3 => 80,
      MarketChartPeriod.year1 => 260,
      MarketChartPeriod.intraday => 0,
    };
    try {
      final root = await _client.fetchKline(
        code: quote.code,
        period: 'day',
        count: count,
      );
      final data = root['data'];
      if (data is! Map) return const [];
      final node = data[quote.code];
      if (node is! Map) return const [];
      final rows = node['day'];
      if (rows is! List) return const [];
      final points = TencentIndexMapper.parseKlineClosePoints(rows);
      FundLog.i('market kline ${quote.code} ${period.label} points=${points.length}');
      return points;
    } catch (e, st) {
      FundLog.e('market kline failed ${quote.code}', error: e, stack: st);
      return const [];
    }
  }
}
