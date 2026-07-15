import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../common/util/fund_log.dart';
import '../../core/fund_data_exception.dart';
import '../../core/fund_parse.dart';

/// 天天基金 fundgz：只负责拉原始 JSONP 文本
class FundgzClient {
  FundgzClient(this._dio);

  final Dio _dio;

  Future<String> fetchValuationJsonp(String code) async {
    final url =
        'https://fundgz.1234567.com.cn/js/$code.js?rt=${DateTime.now().millisecondsSinceEpoch}';
    FundLog.i('fundgz GET $url');
    try {
      // ResponseType.bytes：绕过 Dio 对非法 Content-Type（charset=UTF-8,gbk）的 MIME 解析告警
      final res = await _dio.get<List<int>>(
        url,
        options: Options(responseType: ResponseType.bytes),
      );
      final raw = utf8.decode(res.data ?? const [], allowMalformed: true);
      FundLog.i('fundgz status=${res.statusCode} body=${FundParse.clip(raw)}');
      return raw;
    } on DioException catch (e) {
      throw FundDataException(FundParse.dioErrorMessage(e));
    }
  }
}
