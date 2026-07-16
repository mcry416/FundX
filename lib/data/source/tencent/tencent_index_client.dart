import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../common/util/fund_log.dart';
import 'tencent_index_keys.dart';

/// 腾讯财经指数：快照 `qt.gtimg.cn` + 分时/K 线 `web.ifzq.gtimg.cn`
class TencentIndexClient {
  TencentIndexClient(this._dio);

  final Dio _dio;

  Future<String> fetchRaw(List<TencentIndexKey> keys) async {
    if (keys.isEmpty) return '';
    final codes = keys.map((e) => e.code).join(',');
    final url = 'https://qt.gtimg.cn/q=$codes&_t=${DateTime.now().millisecondsSinceEpoch}';
    FundLog.i('tencent index GET $url');
    final res = await _dio.get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        headers: {
          'Referer': 'https://finance.qq.com/',
          'Accept': '*/*',
        },
      ),
    );
    final bytes = res.data ?? const <int>[];
    // 数字字段为 ASCII；中文名可能是 GBK，业务侧用本地 name，latin1 足够解析涨跌
    return latin1.decode(bytes, allowInvalid: true);
  }

  /// 当日分时：`/appstock/app/minute/query?code=sh000001`
  Future<Map<String, dynamic>> fetchMinute(String code) async {
    final url =
        'https://web.ifzq.gtimg.cn/appstock/app/minute/query?code=$code';
    FundLog.i('tencent minute GET $url');
    final res = await _dio.get<dynamic>(
      url,
      options: Options(
        headers: {
          'Referer': 'https://finance.qq.com/',
          'Accept': 'application/json',
        },
      ),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  /// K 线：`param=sh000001,day,,,60,qfq`；period = day / week / month
  Future<Map<String, dynamic>> fetchKline({
    required String code,
    required String period,
    int count = 60,
  }) async {
    final url =
        'https://web.ifzq.gtimg.cn/appstock/app/fqkline/get?param=$code,$period,,,$count,qfq';
    FundLog.i('tencent kline GET $url');
    final res = await _dio.get<dynamic>(
      url,
      options: Options(
        headers: {
          'Referer': 'https://finance.qq.com/',
          'Accept': 'application/json',
        },
      ),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }
}
