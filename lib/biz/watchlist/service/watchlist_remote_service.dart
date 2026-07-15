import '../../../common/models/fund_models.dart';
import '../../../app/service/fund_api.dart';

/// 自选远程行情解析（委托通用 FundApi）
class WatchlistRemoteService {
  WatchlistRemoteService(this._api);

  final FundApi _api;

  Future<FundValuation> fetchValuation(String code) {
    return _api.fetchValuation(code);
  }
}
