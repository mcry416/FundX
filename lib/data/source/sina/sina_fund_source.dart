import '../../../common/models/fund_models.dart';
import '../../../common/util/fund_log.dart';
import '../../core/fund_data_exception.dart';
import '../../core/fund_parse.dart';
import '../../core/valuation_source.dart';
import '../eastmoney/eastmoney_fund_source.dart';
import 'sina_client.dart';
import 'sina_mapper.dart';

class SinaFundSource implements ValuationSource {
  SinaFundSource(this._client, {EastmoneyValuationSource? nameEnricher})
      : _nameEnricher = nameEnricher;

  final SinaClient _client;
  final EastmoneyValuationSource? _nameEnricher;

  @override
  String get id => 'sina';

  @override
  Future<FundValuation> fetchValuation(String code) async {
    final normalized = FundParse.normalizeCode(code);
    final data = await _client.fetchEstimatePayload(normalized);
    if (data == null) throw FundDataException('新浪估值响应异常');
    var valuation = SinaMapper.toValuation(data, normalized);

    final enricher = _nameEnricher;
    if (enricher != null) {
      try {
        final em = await enricher.fetchValuation(normalized);
        valuation = valuation.copyWith(name: em.name);
      } catch (e) {
        FundLog.i('sina enrich name skipped: $e');
      }
    }
    return valuation;
  }

  Future<List<IntradayPoint>> fetchIntraday(String code) async {
    try {
      final normalized = FundParse.normalizeCode(code);
      final data = await _client.fetchEstimatePayload(normalized);
      if (data == null) return const [];
      return SinaMapper.toIntraday(data);
    } catch (_) {
      return const [];
    }
  }
}
