import '../../../common/models/fund_models.dart';
import '../../core/fund_data_exception.dart';
import '../../core/fund_parse.dart';

/// fundgz JSONP → FundValuation
class FundgzMapper {
  FundgzMapper._();

  static FundValuation toValuation(String jsonp, String fallbackCode) {
    final json = FundParse.unwrapJsonp(jsonp);
    if (json == null) {
      throw FundDataException('估值接口无数据，请确认基金代码 $fallbackCode');
    }

    final name = (json['name'] as String?)?.trim() ?? fallbackCode;
    final nav = FundParse.asDouble(json['dwjz']);
    final estimated = FundParse.asDouble(json['gsz']);
    final change = FundParse.asDouble(json['gszzl']);
    if (nav == null && estimated == null) {
      throw FundDataException('无法解析基金 $fallbackCode 的净值');
    }

    return FundValuation(
      code: (json['fundcode'] as String?)?.trim() ?? fallbackCode,
      name: name,
      navDate: (json['jzrq'] as String?)?.trim() ?? '',
      nav: nav ?? estimated!,
      estimatedNav: estimated ?? nav!,
      estimatedChangePercent: change ?? 0,
      estimateTime: (json['gztime'] as String?)?.trim() ?? '',
    );
  }
}
