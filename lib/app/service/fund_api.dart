import 'dart:convert';

import 'package:dio/dio.dart';

import '../../common/models/fund_models.dart';
import '../../common/util/fund_log.dart';

class FundApiException implements Exception {
  FundApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// 公开行情接口封装（天天基金 / 东方财富），无 API Key、无按次计费。
class FundApi {
  FundApi({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 15),
                headers: {
                  'User-Agent':
                      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36',
                  'Referer': 'https://fund.eastmoney.com/',
                },
              ),
            );

  final Dio _dio;

  /// 盘中实时估值：天天基金 → 新浪 → 东财（模拟器常无法解析 fundgz DNS）
  Future<FundValuation> fetchValuation(String code) async {
    final c = _normalizeCode(code);
    final errors = <String>[];

    Future<FundValuation?> trySource(
      String name,
      Future<FundValuation> Function() run,
    ) async {
      try {
        FundLog.i('fetchValuation try source=$name code=$c');
        final v = await run();
        FundLog.i(
          'fetchValuation ok source=$name code=${v.code} name=${v.name} '
          'estimated=${v.estimatedNav} change=${v.estimatedChangePercent}',
        );
        return v;
      } catch (e, st) {
        FundLog.e('fetchValuation source=$name failed', error: e, stack: st);
        errors.add('$name: $e');
        return null;
      }
    }

    final fromFundgz = await trySource('fundgz', () => _fetchValuationFromFundgz(c));
    if (fromFundgz != null) return fromFundgz;

    final fromSina = await trySource('sina', () => _fetchValuationFromSina(c));
    if (fromSina != null) return fromSina;

    final fromEm = await trySource('eastmoney', () => _fetchValuationFromEastmoney(c));
    if (fromEm != null) return fromEm;

    throw FundApiException(
      '全部估值源失败（真机 DNS 无法解析行情域名）\n${errors.join('\n')}',
    );
  }

  Future<FundValuation> _fetchValuationFromFundgz(String code) async {
    final url =
        'https://fundgz.1234567.com.cn/js/$code.js?rt=${DateTime.now().millisecondsSinceEpoch}';
    FundLog.i('fundgz GET $url');
    try {
      final res = await _dio.get<String>(
        url,
        options: Options(responseType: ResponseType.plain),
      );
      final raw = res.data ?? '';
      FundLog.i('fundgz status=${res.statusCode} body=${_clip(raw)}');

      final json = _unwrapJsonp(raw);
      if (json == null) {
        throw FundApiException('估值接口无数据，请确认基金代码 $code');
      }

      final name = (json['name'] as String?)?.trim() ?? code;
      final nav = _asDouble(json['dwjz']);
      final estimated = _asDouble(json['gsz']);
      final change = _asDouble(json['gszzl']);
      if (nav == null && estimated == null) {
        throw FundApiException('无法解析基金 $code 的净值');
      }

      return FundValuation(
        code: (json['fundcode'] as String?)?.trim() ?? code,
        name: name,
        navDate: (json['jzrq'] as String?)?.trim() ?? '',
        nav: nav ?? estimated!,
        estimatedNav: estimated ?? nav!,
        estimatedChangePercent: change ?? 0,
        estimateTime: (json['gztime'] as String?)?.trim() ?? '',
      );
    } on FundApiException {
      rethrow;
    } on DioException catch (e) {
      throw FundApiException(_dioErrorMessage(e));
    }
  }

  Future<FundValuation> _fetchValuationFromSina(String code) async {
    final url =
        'https://stock.finance.sina.com.cn/fundInfo/api/openapi.php/'
        'FdFundService.getEstimateNetworthPic?symbol=$code';
    FundLog.i('sina GET $url');
    final res = await _dio.get<dynamic>(url);
    FundLog.i('sina status=${res.statusCode} body=${_clip('${res.data}')}');

    final root = res.data;
    if (root is! Map) throw FundApiException('新浪估值响应异常');
    final result = root['result'];
    if (result is! Map) throw FundApiException('新浪估值 result 缺失');
    final data = result['data'];
    if (data is! Map) throw FundApiException('新浪估值 data 缺失');

    final nav = _asDouble(data['worth']);
    final list = data['networth'];
    if (list is! List || list.isEmpty) {
      if (nav == null) throw FundApiException('新浪无估值点');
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
    if (last is! Map) throw FundApiException('新浪估值末点格式异常');
    final estimated = _asDouble(last['pre_nav']);
    final change = _asDouble(last['nav_pct']);
    final time = (last['min_time'] as String?) ?? '';
    final date = (last['pre_date'] as String?) ?? '';
    final baseNav = nav ?? estimated;
    if (baseNav == null || estimated == null) {
      throw FundApiException('新浪估值字段缺失');
    }

    // 名称可能拿不到，再用东财补一次
    String name = code;
    try {
      FundLog.i('sina enrich name via eastmoney code=$code');
      final em = await _fetchValuationFromEastmoney(code);
      name = em.name;
    } catch (e) {
      FundLog.i('sina enrich name skipped: $e');
    }

    return FundValuation(
      code: code,
      name: name,
      navDate: date.isNotEmpty ? date : ((data['worth_date'] as String?) ?? ''),
      nav: baseNav,
      estimatedNav: estimated,
      estimatedChangePercent: change ?? 0,
      estimateTime: date.isEmpty ? time : '$date $time',
    );
  }

  Future<FundValuation> _fetchValuationFromEastmoney(String code) async {
    final url =
        'https://fundmobapi.eastmoney.com/FundMNewApi/FundMNFInfo'
        '?pageIndex=1&pageSize=20&Fcodes=$code'
        '&plat=Android&appType=ttjj&product=EFund&Version=1&deviceid=fundx';
    FundLog.i('eastmoney GET $url');
    final res = await _dio.get<dynamic>(url);
    FundLog.i('eastmoney status=${res.statusCode} body=${_clip('${res.data}')}');

    final root = res.data;
    if (root is! Map) throw FundApiException('东财估值响应异常');
    final datas = root['Datas'];
    if (datas is! List || datas.isEmpty) {
      throw FundApiException('东财未找到基金 $code');
    }
    final item = datas.first;
    if (item is! Map) throw FundApiException('东财估值条目异常');

    final name = (item['SHORTNAME'] as String?)?.trim() ?? code;
    final nav = _asDouble(item['NAV']);
    final estimated = _asDouble(item['GSZ']) ?? nav;
    final change = _asDouble(item['GSZZL']) ?? _asDouble(item['NAVCHGRT']) ?? 0;
    final navDate = (item['PDATE'] as String?)?.trim() ?? '';
    final estimateTime = (item['GZTIME'] as String?)?.trim() ?? navDate;

    if (nav == null && estimated == null) {
      throw FundApiException('东财无法解析净值');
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

  String _dioErrorMessage(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return '网络超时，请检查网络后重试';
      case DioExceptionType.connectionError:
        return '网络连接失败（DNS/无网）: ${e.message}';
      case DioExceptionType.badResponse:
        return '估值接口 HTTP ${e.response?.statusCode}';
      case DioExceptionType.cancel:
        return '请求已取消';
      default:
        return '网络错误: ${e.message ?? e.type.name}';
    }
  }

  String _clip(String text, [int max = 240]) {
    final t = text.replaceAll('\n', ' ');
    if (t.length <= max) return t;
    return '${t.substring(0, max)}…';
  }

  /// 历史净值：东财 F10 lsjz HTML 表
  Future<List<NavPoint>> fetchNavHistory(String code, {int pages = 3, int perPage = 20}) async {
    final c = _normalizeCode(code);
    final points = <NavPoint>[];

    for (var page = 1; page <= pages; page++) {
      final url =
          'https://fundf10.eastmoney.com/F10DataApi.aspx?type=lsjz&code=$c&page=$page&per=$perPage&sdate=&edate=';
      final res = await _dio.get<String>(url, options: Options(responseType: ResponseType.plain));
      final html = res.data ?? '';
      final pagePoints = _parseLsjz(html);
      if (pagePoints.isEmpty) break;
      points.addAll(pagePoints);
      if (pagePoints.length < perPage) break;
    }

    points.sort((a, b) => a.date.compareTo(b.date));
    return points;
  }

  /// 当日分时估值：优先新浪估算曲线，失败再试东财移动端
  Future<List<IntradayPoint>> fetchIntraday(String code) async {
    final c = _normalizeCode(code);
    final fromSina = await _fetchIntradayFromSina(c);
    if (fromSina.isNotEmpty) return fromSina;
    return _fetchIntradayFromEastmoney(c);
  }

  /// 多周期历史净值（东财 FundNetDiagram）
  /// RANGE: y/3y/6y/n/3n/5n/ln
  Future<List<NavPoint>> fetchNavByRange(String code, String range) async {
    final c = _normalizeCode(code);
    final url =
        'https://fundmobapi.eastmoney.com/FundMApi/FundNetDiagram.ashx'
        '?FCODE=$c&RANGE=$range&deviceid=Wap&plat=Wap&product=EFund&version=2.0.0'
        '&_=${DateTime.now().millisecondsSinceEpoch}';
    FundLog.i('navByRange GET range=$range $url');
    final res = await _dio.get<dynamic>(url);
    final root = res.data;
    if (root is! Map) return const [];
    final list = root['Datas'];
    if (list is! List) return const [];

    final points = <NavPoint>[];
    for (final item in list) {
      if (item is! Map) continue;
      final date = DateTime.tryParse(item['FSRQ']?.toString() ?? '');
      final nav = _asDouble(item['DWJZ']);
      if (date == null || nav == null) continue;
      points.add(
        NavPoint(
          date: date,
          value: nav,
          changePercent: _asDouble(item['JZZZL']),
        ),
      );
    }
    points.sort((a, b) => a.date.compareTo(b.date));
    return points;
  }

  /// 近 N 年：拉成立以来再截取
  Future<List<NavPoint>> fetchNavLastYears(String code, int years) async {
    final all = await fetchNavByRange(code, 'ln');
    if (all.isEmpty) return all;
    final cutoff = DateTime.now().subtract(Duration(days: 365 * years));
    final filtered = all.where((p) => !p.date.isBefore(cutoff)).toList();
    return filtered.length >= 2 ? filtered : all;
  }

  /// 基金前十大重仓股 + 行情涨跌
  Future<FundHoldingsSnapshot> fetchHoldings(String code) async {
    final c = _normalizeCode(code);
    final url =
        'https://fundmobapi.eastmoney.com/FundMNewApi/FundMNInverstPosition'
        '?FCODE=$c&deviceid=Wap&plat=Wap&product=EFund&version=2.0.0'
        '&_=${DateTime.now().millisecondsSinceEpoch}';
    FundLog.i('holdings GET $url');
    final res = await _dio.get<dynamic>(url);
    final root = res.data;
    if (root is! Map) return const FundHoldingsSnapshot(items: []);

    final datas = root['Datas'];
    final reportDate = root['Expansion']?.toString();
    if (datas is! Map) return FundHoldingsSnapshot(items: const [], reportDate: reportDate);

    final stocks = datas['fundStocks'];
    if (stocks is! List || stocks.isEmpty) {
      return FundHoldingsSnapshot(items: const [], reportDate: reportDate);
    }

    final items = <FundHolding>[];
    for (final raw in stocks) {
      if (raw is! Map) continue;
      final code = (raw['GPDM'] as String?)?.trim() ?? '';
      final name = (raw['GPJC'] as String?)?.trim() ?? code;
      final weight = _asDouble(raw['JZBL']) ?? 0;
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

    final quoted = await _enrichHoldingQuotes(items);
    return FundHoldingsSnapshot(items: quoted, reportDate: reportDate);
  }

  Future<List<FundHolding>> _enrichHoldingQuotes(List<FundHolding> items) async {
    if (items.isEmpty) return items;
    try {
      final secids = <String>[];
      for (final h in items) {
        final sid = _toSecid(h.code, h.market);
        if (sid != null) secids.add(sid);
      }
      if (secids.isEmpty) return items;

      final url =
          'https://push2.eastmoney.com/api/qt/ulist.np/get'
          '?fltt=2&fields=f2,f3,f12,f14&secids=${secids.join(',')}';
      final res = await _dio.get<dynamic>(url);
      final root = res.data;
      if (root is! Map) return items;
      final data = root['data'];
      if (data is! Map) return items;
      final diff = data['diff'];
      if (diff is! List) return items;

      final byCode = <String, double>{};
      for (final row in diff) {
        if (row is! Map) continue;
        final code = row['f12']?.toString();
        final chg = _asDouble(row['f3']);
        if (code != null && chg != null) byCode[code] = chg;
      }

      return [
        for (final h in items)
          FundHolding(
            code: h.code,
            name: h.name,
            weight: h.weight,
            changePercent: byCode[h.code] ?? h.changePercent,
            changeType: h.changeType,
            market: h.market,
          ),
      ];
    } catch (e) {
      FundLog.i('enrich holding quotes skipped: $e');
      return items;
    }
  }

  /// 1=沪 0=深；科创板/创业板等按代码推断
  String? _toSecid(String code, String? market) {
    final c = code.trim();
    if (c.isEmpty) return null;
    if (RegExp(r'^[0-9]{5}$').hasMatch(c) || c.startsWith('0') && c.length == 5) {
      // HK-ish skip for MVP
    }
    if (!RegExp(r'^\d{6}$').hasMatch(c)) return null;

    final m = market?.trim();
    if (m == '1') return '1.$c';
    if (m == '0') return '0.$c';

    if (c.startsWith('6') || c.startsWith('9')) return '1.$c';
    return '0.$c';
  }

  Future<List<IntradayPoint>> _fetchIntradayFromSina(String code) async {
    try {
      final url =
          'https://stock.finance.sina.com.cn/fundInfo/api/openapi.php/'
          'FdFundService.getEstimateNetworthPic?symbol=$code';
      final res = await _dio.get<dynamic>(url);
      final root = res.data;
      if (root is! Map) return const [];
      final result = root['result'];
      if (result is! Map) return const [];
      final data = result['data'];
      if (data is! Map) return const [];
      final list = data['networth'];
      if (list is! List) return const [];

      final points = <IntradayPoint>[];
      for (final item in list) {
        if (item is! Map) continue;
        final timeRaw = item['min_time']?.toString() ?? '';
        final time = timeRaw.length >= 5 ? timeRaw.substring(0, 5) : timeRaw;
        final value = _asDouble(item['pre_nav']);
        final change = _asDouble(item['nav_pct']);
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
    } catch (_) {
      return const [];
    }
  }

  Future<List<IntradayPoint>> _fetchIntradayFromEastmoney(String code) async {
    try {
      final url =
          'https://fundmobapi.eastmoney.com/FundMApi/FundVarietieValuationDetail.ashx'
          '?FCODE=$code&deviceid=Wap&plat=Wap&product=EFund&version=2.0.0'
          '&_=${DateTime.now().millisecondsSinceEpoch}';
      final res = await _dio.get<dynamic>(url);
      final data = res.data;
      if (data is! Map) return const [];

      final list = data['Datas'];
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
    } catch (_) {
      return const [];
    }
  }

  String _normalizeCode(String code) {
    final digits = code.trim().replaceAll(RegExp(r'\D'), '');
    if (digits.length != 6) {
      throw FundApiException('基金代码须为 6 位数字');
    }
    return digits;
  }

  Map<String, dynamic>? _unwrapJsonp(String raw) {
    final text = raw.trim();
    if (text.isEmpty || text == 'jsonpgz();' || text == 'jsonpgz(null);') {
      return null;
    }
    final start = text.indexOf('(');
    final end = text.lastIndexOf(')');
    if (start < 0 || end <= start) return null;
    final payload = text.substring(start + 1, end).trim();
    if (payload.isEmpty || payload == 'null') return null;
    final decoded = jsonDecode(payload);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return null;
  }

  List<NavPoint> _parseLsjz(String html) {
    final rowRe = RegExp(r'<tr[^>]*>(.*?)</tr>', caseSensitive: false, dotAll: true);
    final cellRe = RegExp(r'<td[^>]*>(.*?)</td>', caseSensitive: false, dotAll: true);
    final points = <NavPoint>[];

    for (final row in rowRe.allMatches(html)) {
      final cells = cellRe
          .allMatches(row.group(1)!)
          .map((m) => _stripHtml(m.group(1)!))
          .toList();
      if (cells.length < 2) continue;
      final date = DateTime.tryParse(cells[0]);
      final nav = double.tryParse(cells[1]);
      if (date == null || nav == null) continue;
      final change = cells.length > 3 ? double.tryParse(cells[3].replaceAll('%', '')) : null;
      points.add(NavPoint(date: date, value: nav, changePercent: change));
    }
    return points;
  }

  String _stripHtml(String input) {
    return input
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .trim();
  }

  double? _asDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }
}
