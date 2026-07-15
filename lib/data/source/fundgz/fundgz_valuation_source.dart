import '../../core/fund_parse.dart';
import '../../core/valuation_source.dart';
import 'fundgz_client.dart';
import 'fundgz_mapper.dart';
import '../../../common/models/fund_models.dart';

class FundgzValuationSource implements ValuationSource {
  FundgzValuationSource(this._client);

  final FundgzClient _client;

  @override
  String get id => 'fundgz';

  @override
  Future<FundValuation> fetchValuation(String code) async {
    final normalized = FundParse.normalizeCode(code);
    final raw = await _client.fetchValuationJsonp(normalized);
    return FundgzMapper.toValuation(raw, normalized);
  }
}
