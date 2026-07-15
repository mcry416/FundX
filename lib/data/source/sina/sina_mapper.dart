import '../../../common/models/fund_models.dart';
import '../../core/fund_data_exception.dart';
import '../../core/fund_parse.dart';

class SinaMapper {
  SinaMapper._();

  static FundValuation toValuation(Map<String, dynamic> data, String code) {
    final nav = FundParse.asDouble(data['worth']);
    final list = data['networth'];
    if (list is! List || list.isEmpty) {
      if (nav == null) throw FundDataException('新浪无估值点');
      return FundValuation(
        code: code,
        name: code,
        navDate: (data['worth_date'] as String?) ?? '',
        nav: nav,
        estimatedNav: nav,
        estimatedChangePercent: 0,
        estimateTime: '',
      );
    }

    final last = list.last;
    if (last is! Map) throw FundDataException('新浪估值末点格式异常');
    final estimated = FundParse.asDouble(last['pre_nav']);
    final change = FundParse.asDouble(last['nav_pct']);
    final time = (last['min_time'] as String?) ?? '';
    final date = (last['pre_date'] as String?) ?? '';
    final baseNav = nav ?? estimated;
    if (baseNav == null || estimated == null) {
      throw FundDataException('新浪估值字段缺失');
    }

    return FundValuation(
      code: code,
      name: code,
      navDate: date.isNotEmpty ? date : ((data['worth_date'] as String?) ?? ''),
      nav: baseNav,
      estimatedNav: estimated,
      estimatedChangePercent: change ?? 0,
      estimateTime: date.isEmpty ? time : '$date $time',
    );
  }

  static List<IntradayPoint> toIntraday(Map<String, dynamic> data) {
    final list = data['networth'];
    if (list is! List) return const [];
    final points = <IntradayPoint>[];
    for (final item in list) {
      if (item is! Map) continue;
      final timeRaw = item['min_time']?.toString() ?? '';
      final time = timeRaw.length >= 5 ? timeRaw.substring(0, 5) : timeRaw;
      final value = FundParse.asDouble(item['pre_nav']);
      final change = FundParse.asDouble(item['nav_pct']);
      if (time.isEmpty || value == null) continue;
      points.add(
        IntradayPoint(
          time: time,
          value: value,
          changePercent: change ?? 0,
        ),
      );
    }
    return points;
  }
}
