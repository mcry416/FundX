import '../../../common/models/fund_models.dart';
import '../../../data/repository/fund_repository.dart';

/// 自选远程行情：委托 data 模块仓库
class WatchlistRemoteService {
  WatchlistRemoteService(this._repo);

  final FundRepository _repo;

  Future<FundValuation> fetchValuation(String code) {
    return _repo.fetchValuation(code);
  }

  Future<double?> fetchYesterdayChangePercent(String code) {
    return _repo.fetchLatestPublishedChangePercent(code);
  }
}
