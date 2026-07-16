import '../../common/models/fund_models.dart';
import '../../common/util/fund_log.dart';
import '../core/fund_data_exception.dart';
import '../core/fund_parse.dart';
import '../core/valuation_source.dart';
import '../source/eastmoney/eastmoney_fund_source.dart';
import '../source/fundgz/fundgz_valuation_source.dart';
import '../source/sina/sina_fund_source.dart';

/// 行情统一仓库：对外只暴露领域模型，内部做多源编排与兜底
class FundRepository {
  FundRepository({
    required FundgzValuationSource fundgz,
    required SinaFundSource sina,
    required EastmoneyFundSource eastmoney,
    List<ValuationSource>? valuationFallbackOrder,
  })  : _sina = sina,
        _eastmoney = eastmoney,
        _valuationSources = valuationFallbackOrder ?? [fundgz, sina, eastmoney];

  final SinaFundSource _sina;
  final EastmoneyFundSource _eastmoney;
  final List<ValuationSource> _valuationSources;

  /// 估值：按配置的源顺序兜底
  Future<FundValuation> fetchValuation(String code) async {
    final normalized = FundParse.normalizeCode(code);
    final errors = <String>[];

    for (final source in _valuationSources) {
      try {
        FundLog.i('repository valuation try source=${source.id} code=$normalized');
        final v = await source.fetchValuation(normalized);
        FundLog.i(
          'repository valuation ok source=${source.id} '
          'name=${v.name} estimated=${v.estimatedNav}',
        );
        return v;
      } catch (e, st) {
        FundLog.e('repository valuation source=${source.id} failed', error: e, stack: st);
        errors.add('${source.id}: $e');
      }
    }

    throw FundDataException(
      '全部估值源失败\n${errors.join('\n')}',
    );
  }

  Future<List<IntradayPoint>> fetchIntraday(String code) async {
    final fromSina = await _sina.fetchIntraday(code);
    if (fromSina.isNotEmpty) return fromSina;
    return _eastmoney.fetchIntraday(code);
  }

  Future<List<NavPoint>> fetchNavByRange(String code, String range) {
    return _eastmoney.fetchNavByRange(code, range);
  }

  Future<List<NavPoint>> fetchNavHistory(
    String code, {
    int pages = 3,
    int perPage = 20,
  }) {
    return _eastmoney.fetchNavHistory(code, pages: pages, perPage: perPage);
  }

  Future<List<NavPoint>> fetchNavLastYears(String code, int years) {
    return _eastmoney.fetchNavLastYears(code, years);
  }

  Future<FundHoldingsSnapshot> fetchHoldings(String code) {
    return _eastmoney.fetchHoldings(code);
  }

  /// 最近一个已公布净值日的日涨跌幅（用于昨日收益估算）
  Future<double?> fetchLatestPublishedChangePercent(String code) async {
    final points = await fetchNavByRange(code, 'y');
    if (points.isEmpty) return null;
    return points.last.changePercent;
  }

  /// 搜索基金：优先东财在线联想，空结果或异常时走本地全量目录
  Future<List<FundSearchHit>> searchFunds(String keyword) async {
    final q = keyword.trim();
    if (q.isEmpty) return const [];

    try {
      final online = await _eastmoney.suggestFunds(q);
      if (online.isNotEmpty) {
        FundLog.i('repository search online hits=${online.length} q=$q');
        return online;
      }
    } catch (e, st) {
      FundLog.e('repository search online failed', error: e, stack: st);
    }

    try {
      final local = await _eastmoney.searchCatalog(q);
      FundLog.i('repository search catalog hits=${local.length} q=$q');
      return local;
    } catch (e, st) {
      FundLog.e('repository search catalog failed', error: e, stack: st);
      return const [];
    }
  }
}
