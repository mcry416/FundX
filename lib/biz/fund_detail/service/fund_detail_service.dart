import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/models/fund_models.dart';
import '../../../data/news/models/news_item.dart';
import '../../../data/news/providers.dart';
import '../../../data/news/repository/news_repository.dart';
import '../../../data/providers.dart';
import '../../../data/repository/fund_repository.dart';

class FundDetailService {
  FundDetailService(this._repo, this._news);

  final FundRepository _repo;
  final NewsRepository _news;

  Future<FundValuation> fetchValuation(String code) => _repo.fetchValuation(code);

  Future<List<IntradayPoint>> fetchIntraday(String code) =>
      _repo.fetchIntraday(code);

  Future<FundHoldingsSnapshot> fetchHoldings(String code) =>
      _repo.fetchHoldings(code);

  Future<List<NavPoint>> fetchChartPoints(String code, ChartPeriod period) async {
    switch (period) {
      case ChartPeriod.intraday:
        return const [];
      case ChartPeriod.month1:
        return _repo.fetchNavByRange(code, 'y');
      case ChartPeriod.month3:
        return _repo.fetchNavByRange(code, '3y');
      case ChartPeriod.month6:
        return _repo.fetchNavByRange(code, '6y');
      case ChartPeriod.year1:
        return _repo.fetchNavByRange(code, 'n');
      case ChartPeriod.year3:
        return _repo.fetchNavByRange(code, '3n');
      case ChartPeriod.sinceInception:
        return _repo.fetchNavByRange(code, 'ln');
    }
  }

  Future<List<NewsItem>> fetchNews({
    required String fundCode,
    required String fundName,
    required List<FundHolding> holdings,
  }) {
    return _news.fetchForFund(
      NewsQuery(
        fundCode: fundCode,
        fundName: fundName,
        holdingCodes: [
          for (final h in holdings.take(8))
            (code: h.code, market: h.market, name: h.name),
        ],
      ),
    );
  }

  Future<double?> fetchYesterdayChangePercent(String code) {
    return _repo.fetchLatestPublishedChangePercent(code);
  }

  Future<
      ({
        FundValuation valuation,
        List<IntradayPoint> intraday,
        FundHoldingsSnapshot holdings,
        List<NavPoint> month1,
      })> fetchBootstrap(String code) async {
    final results = await Future.wait([
      fetchValuation(code),
      fetchIntraday(code),
      fetchHoldings(code),
      fetchChartPoints(code, ChartPeriod.month1),
    ]);
    return (
      valuation: results[0] as FundValuation,
      intraday: results[1] as List<IntradayPoint>,
      holdings: results[2] as FundHoldingsSnapshot,
      month1: results[3] as List<NavPoint>,
    );
  }
}

final fundDetailServiceProvider = Provider<FundDetailService>((ref) {
  return FundDetailService(
    ref.watch(fundRepositoryProvider),
    ref.watch(newsRepositoryProvider),
  );
});
