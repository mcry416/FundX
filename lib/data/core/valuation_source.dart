import '../../common/models/fund_models.dart';

/// 单个估值数据源适配契约：raw → 领域模型
abstract class ValuationSource {
  String get id;
  Future<FundValuation> fetchValuation(String code);
}
