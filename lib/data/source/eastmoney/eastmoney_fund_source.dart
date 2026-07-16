import '../../../common/models/fund_models.dart';
import '../../../common/util/fund_log.dart';
import '../../core/fund_data_exception.dart';
import '../../core/fund_parse.dart';
import '../../core/valuation_source.dart';
import 'eastmoney_client.dart';
import 'eastmoney_mapper.dart';

class EastmoneyFundSource implements ValuationSource {
  EastmoneyFundSource(this._client);

  final EastmoneyClient _client;

  @override
  String get id => 'eastmoney';

  @override
  Future<FundValuation> fetchValuation(String code) async {
    final normalized = FundParse.normalizeCode(code);
    final root = await _client.fetchFundInfo(normalized);
    if (root == null) throw FundDataException('东财估值响应异常');
    return EastmoneyMapper.toValuation(root, normalized);
  }

  Future<List<NavPoint>> fetchNavByRange(String code, String range) async {
    final normalized = FundParse.normalizeCode(code);
    final root = await _client.fetchNavDiagram(normalized, range);
    if (root == null) return const [];
    return EastmoneyMapper.toNavPointsFromDiagram(root);
  }

  Future<List<NavPoint>> fetchNavHistory(
    String code, {
    int pages = 3,
    int perPage = 20,
  }) async {
    final normalized = FundParse.normalizeCode(code);
    final points = <NavPoint>[];
    for (var page = 1; page <= pages; page++) {
      final html = await _client.fetchLsjzHtml(
        normalized,
        page: page,
        perPage: perPage,
      );
      final pagePoints = EastmoneyMapper.toNavPointsFromLsjz(html);
      if (pagePoints.isEmpty) break;
      points.addAll(pagePoints);
      if (pagePoints.length < perPage) break;
    }
    points.sort((a, b) => a.date.compareTo(b.date));
    return points;
  }

  Future<List<NavPoint>> fetchNavLastYears(String code, int years) async {
    final all = await fetchNavByRange(code, 'ln');
    if (all.isEmpty) return all;
    final cutoff = DateTime.now().subtract(Duration(days: 365 * years));
    final filtered = all.where((p) => !p.date.isBefore(cutoff)).toList();
    return filtered.length >= 2 ? filtered : all;
  }

  Future<FundHoldingsSnapshot> fetchHoldings(String code) async {
    final normalized = FundParse.normalizeCode(code);
    final root = await _client.fetchHoldings(normalized);
    if (root == null) return const FundHoldingsSnapshot(items: []);
    final snapshot = EastmoneyMapper.toHoldings(root);
    final quoted = await _enrichQuotes(snapshot.items);
    return FundHoldingsSnapshot(items: quoted, reportDate: snapshot.reportDate);
  }

  Future<List<IntradayPoint>> fetchIntraday(String code) async {
    try {
      final normalized = FundParse.normalizeCode(code);
      final root = await _client.fetchIntraday(normalized);
      if (root == null) return const [];
      return EastmoneyMapper.toIntraday(root);
    } catch (_) {
      return const [];
    }
  }

  /// 东财在线联想；失败返回空列表（由仓库走本地目录兜底）
  Future<List<FundSearchHit>> suggestFunds(String keyword) async {
    final q = keyword.trim();
    if (q.isEmpty) return const [];
    try {
      final root = await _client.fetchFundSuggest(q);
      if (root == null) return const [];
      return EastmoneyMapper.toSearchHits(root);
    } catch (e, st) {
      FundLog.e('eastmoney suggest failed', error: e, stack: st);
      return const [];
    }
  }

  List<FundSearchHit>? _catalog;

  /// 全量代码表（内存缓存）；首次会拉 ~2MB JS
  Future<List<FundSearchHit>> loadCatalog({bool force = false}) async {
    if (!force && _catalog != null) return _catalog!;
    final js = await _client.fetchFundCodeCatalogJs();
    final hits = EastmoneyMapper.toCatalogHits(js);
    _catalog = hits;
    FundLog.i('fund catalog loaded count=${hits.length}');
    return hits;
  }

  /// 本地模糊搜索：代码前缀 / 名称包含 / 拼音前缀（不区分大小写）
  Future<List<FundSearchHit>> searchCatalog(String keyword, {int limit = 30}) async {
    final q = keyword.trim();
    if (q.isEmpty) return const [];
    final catalog = await loadCatalog();
    final lower = q.toLowerCase();
    final upper = q.toUpperCase();
    final out = <FundSearchHit>[];

    // 1) 代码前缀优先
    for (final h in catalog) {
      if (h.code.startsWith(q)) {
        out.add(h);
        if (out.length >= limit) return out;
      }
    }
    final codes = out.map((e) => e.code).toSet();

    // 2) 拼音缩写前缀
    for (final h in catalog) {
      if (codes.contains(h.code)) continue;
      if (h.pinyin.toUpperCase().startsWith(upper)) {
        out.add(h);
        codes.add(h.code);
        if (out.length >= limit) return out;
      }
    }

    // 3) 名称包含
    for (final h in catalog) {
      if (codes.contains(h.code)) continue;
      if (h.name.toLowerCase().contains(lower)) {
        out.add(h);
        codes.add(h.code);
        if (out.length >= limit) return out;
      }
    }
    return out;
  }

  Future<List<FundHolding>> _enrichQuotes(List<FundHolding> items) async {
    if (items.isEmpty) return items;
    try {
      final secids = <String>[
        for (final h in items)
          if (FundParse.toSecid(h.code, h.market) != null)
            FundParse.toSecid(h.code, h.market)!,
      ];
      if (secids.isEmpty) return items;
      final root = await _client.fetchQuotes(secids);
      if (root == null) return items;
      final byCode = EastmoneyMapper.toQuoteChanges(root);
      return [
        for (final h in items)
          FundHolding(
            code: h.code,
            name: h.name,
            weight: h.weight,
            changePercent: byCode[h.code] ?? h.changePercent,
            changeType: h.changeType,
            market: h.market,
          ),
      ];
    } catch (e) {
      FundLog.i('enrich holding quotes skipped: $e');
      return items;
    }
  }
}

/// 仅估值（给新浪补名称时可复用）
typedef EastmoneyValuationSource = EastmoneyFundSource;
