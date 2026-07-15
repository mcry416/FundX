import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/network/providers.dart';
import '../../../app/service/fund_api.dart';
import '../../../common/models/fund_models.dart';

/// 详情页接口数据解析
class FundDetailService {
  FundDetailService(this._api);

  final FundApi _api;

  Future<FundValuation> fetchValuation(String code) => _api.fetchValuation(code);

  Future<List<NavPoint>> fetchNavHistory(String code) =>
      _api.fetchNavHistory(code);

  Future<List<IntradayPoint>> fetchIntraday(String code) =>
      _api.fetchIntraday(code);

  Future<({FundValuation valuation, List<NavPoint> history, List<IntradayPoint> intraday})>
      fetchAll(String code) async {
    final results = await Future.wait([
      fetchValuation(code),
      fetchNavHistory(code),
      fetchIntraday(code),
    ]);
    return (
      valuation: results[0] as FundValuation,
      history: results[1] as List<NavPoint>,
      intraday: results[2] as List<IntradayPoint>,
    );
  }
}

final fundDetailServiceProvider = Provider<FundDetailService>((ref) {
  return FundDetailService(ref.watch(fundApiProvider));
});
