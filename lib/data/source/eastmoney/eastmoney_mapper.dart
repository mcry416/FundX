import '../../../common/models/fund_models.dart';
import '../../core/fund_data_exception.dart';
import '../../core/fund_parse.dart';

class EastmoneyMapper {
  EastmoneyMapper._();

  static FundValuation toValuation(Map<String, dynamic> root, String code) {
    final datas = root['Datas'];
    if (datas is! List || datas.isEmpty) {
      throw FundDataException('东财未找到基金 $code');
    }
    final item = datas.first;
    if (item is! Map) throw FundDataException('东财估值条目异常');

    final name = (item['SHORTNAME'] as String?)?.trim() ?? code;
    final nav = FundParse.asDouble(item['NAV']);
    final estimated = FundParse.asDouble(item['GSZ']) ?? nav;
    final change =
        FundParse.asDouble(item['GSZZL']) ?? FundParse.asDouble(item['NAVCHGRT']) ?? 0;
    final navDate = (item['PDATE'] as String?)?.trim() ?? '';
    final estimateTime = (item['GZTIME'] as String?)?.trim() ?? navDate;

    if (nav == null && estimated == null) {
      throw FundDataException('东财无法解析净值');
    }

    return FundValuation(
      code: (item['FCODE'] as String?)?.trim() ?? code,
      name: name,
      navDate: navDate,
      nav: nav ?? estimated!,
      estimatedNav: estimated ?? nav!,
      estimatedChangePercent: change,
      estimateTime: estimateTime,
    );
  }

  static List<NavPoint> toNavPointsFromDiagram(Map<String, dynamic> root) {
    final list = root['Datas'];
    if (list is! List) return const [];
    final points = <NavPoint>[];
    for (final item in list) {
      if (item is! Map) continue;
      final date = DateTime.tryParse(item['FSRQ']?.toString() ?? '');
      final nav = FundParse.asDouble(item['DWJZ']);
      if (date == null || nav == null) continue;
      points.add(
        NavPoint(
          date: date,
          value: nav,
          changePercent: FundParse.asDouble(item['JZZZL']),
        ),
      );
    }
    points.sort((a, b) => a.date.compareTo(b.date));
    return points;
  }

  static List<NavPoint> toNavPointsFromLsjz(String html) {
    final rowRe = RegExp(r'<tr[^>]*>(.*?)</tr>', caseSensitive: false, dotAll: true);
    final cellRe = RegExp(r'<td[^>]*>(.*?)</td>', caseSensitive: false, dotAll: true);
    final points = <NavPoint>[];

    for (final row in rowRe.allMatches(html)) {
      final cells = cellRe
          .allMatches(row.group(1)!)
          .map((m) => FundParse.stripHtml(m.group(1)!))
          .toList();
      if (cells.length < 2) continue;
      final date = DateTime.tryParse(cells[0]);
      final nav = double.tryParse(cells[1]);
      if (date == null || nav == null) continue;
      final change =
          cells.length > 3 ? double.tryParse(cells[3].replaceAll('%', '')) : null;
      points.add(NavPoint(date: date, value: nav, changePercent: change));
    }
    return points;
  }

  static FundHoldingsSnapshot toHoldings(Map<String, dynamic> root) {
    final datas = root['Datas'];
    final reportDate = root['Expansion']?.toString();
    if (datas is! Map) {
      return FundHoldingsSnapshot(items: const [], reportDate: reportDate);
    }
    final stocks = datas['fundStocks'];
    if (stocks is! List || stocks.isEmpty) {
      return FundHoldingsSnapshot(items: const [], reportDate: reportDate);
    }

    final items = <FundHolding>[];
    for (final raw in stocks) {
      if (raw is! Map) continue;
      final code = (raw['GPDM'] as String?)?.trim() ?? '';
      final name = (raw['GPJC'] as String?)?.trim() ?? code;
      final weight = FundParse.asDouble(raw['JZBL']) ?? 0;
      if (code.isEmpty) continue;
      items.add(
        FundHolding(
          code: code,
          name: name,
          weight: weight,
          changeType: raw['PCTNVCHGTYPE']?.toString(),
          market: (raw['NEWTEXCH'] ?? raw['TEXCH'])?.toString(),
        ),
      );
    }
    return FundHoldingsSnapshot(items: items, reportDate: reportDate);
  }

  static Map<String, double> toQuoteChanges(Map<String, dynamic> root) {
    final data = root['data'];
    if (data is! Map) return const {};
    final diff = data['diff'];
    if (diff is! List) return const {};
    final byCode = <String, double>{};
    for (final row in diff) {
      if (row is! Map) continue;
      final code = row['f12']?.toString();
      final chg = FundParse.asDouble(row['f3']);
      if (code != null && chg != null) byCode[code] = chg;
    }
    return byCode;
  }

  static List<IntradayPoint> toIntraday(Map<String, dynamic> root) {
    final list = root['Datas'];
    if (list is! List) return const [];
    final points = <IntradayPoint>[];
    for (final item in list) {
      if (item is! String) continue;
      final parts = item.split(',');
      if (parts.length < 3) continue;
      final value = double.tryParse(parts[1]);
      final change = double.tryParse(parts[2]);
      if (value == null || change == null) continue;
      points.add(IntradayPoint(time: parts[0], value: value, changePercent: change));
    }
    return points;
  }

  /// 东财联想：只保留基金（CATEGORY=700），去掉指数等
  static List<FundSearchHit> toSearchHits(Map<String, dynamic> root) {
    final list = root['Datas'];
    if (list is! List) return const [];
    final hits = <FundSearchHit>[];
    final seen = <String>{};
    for (final item in list) {
      if (item is! Map) continue;
      final category = item['CATEGORY'];
      final categoryDesc = item['CATEGORYDESC']?.toString() ?? '';
      final isFund = category == 700 || categoryDesc == '基金';
      if (!isFund) continue;

      final code = (item['CODE'] ?? item['_id'])?.toString().trim() ?? '';
      if (!RegExp(r'^\d{6}$').hasMatch(code) || !seen.add(code)) continue;

      final name = (item['NAME'] as String?)?.trim() ?? code;
      final pinyin = (item['JP'] as String?)?.trim() ?? '';
      var typeLabel = categoryDesc;
      final base = item['FundBaseInfo'];
      if (base is Map) {
        final ftype = base['FTYPE']?.toString().trim();
        if (ftype != null && ftype.isNotEmpty) typeLabel = ftype;
      }
      hits.add(
        FundSearchHit(
          code: code,
          name: name,
          pinyin: pinyin,
          typeLabel: typeLabel,
        ),
      );
    }
    return hits;
  }

  /// 解析 `fundcode_search.js`：`["代码","拼音","名称","类型","全拼"]`
  static List<FundSearchHit> toCatalogHits(String js) {
    final re = RegExp(
      r'\["(\d{6})","([^"]*)","([^"]*)","([^"]*)","([^"]*)"\]',
    );
    final hits = <FundSearchHit>[];
    for (final m in re.allMatches(js)) {
      hits.add(
        FundSearchHit(
          code: m.group(1)!,
          pinyin: m.group(2) ?? '',
          name: m.group(3) ?? m.group(1)!,
          typeLabel: m.group(4) ?? '',
        ),
      );
    }
    return hits;
  }
}
