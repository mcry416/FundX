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
      final res = await _dio.get<String>(
        url,
        options: Options(responseType: ResponseType.plain),
      );
      final raw = res.data ?? '';
      FundLog.i('fundgz status=${res.statusCode} body=${FundParse.clip(raw)}');
      return raw;
    } on DioException catch (e) {
      throw FundDataException(FundParse.dioErrorMessage(e));
    }
  }
}
