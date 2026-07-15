import 'package:dio/dio.dart';

import '../../../common/util/fund_log.dart';
import '../../core/fund_parse.dart';

/// 新浪基金估算接口：返回原始 JSON map
class SinaClient {
  SinaClient(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>?> fetchEstimatePayload(String code) async {
    final url =
        'https://stock.finance.sina.com.cn/fundInfo/api/openapi.php/'
        'FdFundService.getEstimateNetworthPic?symbol=$code';
    FundLog.i('sina GET $url');
    final res = await _dio.get<dynamic>(
      url,
      options: Options(responseType: ResponseType.plain),
    );
    FundLog.i('sina status=${res.statusCode} body=${FundParse.clip('${res.data}')}');
    final root = FundParse.asJsonMap(res.data);
    if (root == null) return null;
    final result = root['result'];
    if (result is! Map) return null;
    final data = result['data'];
    if (data is! Map) return null;
    return Map<String, dynamic>.from(data);
  }
}
