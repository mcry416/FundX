import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../common/util/fund_log.dart';
import 'tencent_index_keys.dart';

/// 腾讯财经指数快照：`https://qt.gtimg.cn/q=sh000001,sz399001,...`
///
/// 浏览器端开源项目用 script 注入；Flutter 直接 GET 同一 URL 即可。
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
    final text = latin1.decode(bytes, allowInvalid: true);
    FundLog.i('tencent index status=${res.statusCode} bytes=${bytes.length}');
    return text;
  }
}
