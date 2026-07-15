import 'package:dio/dio.dart';

import '../../../common/util/fund_log.dart';
import '../../core/fund_parse.dart';

/// 东方财富相关接口：只返回原始响应，不做领域转换
class EastmoneyClient {
  EastmoneyClient(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>?> fetchFundInfo(String code) async {
    final url =
        'https://fundmobapi.eastmoney.com/FundMNewApi/FundMNFInfo'
        '?pageIndex=1&pageSize=20&Fcodes=$code'
        '&plat=Android&appType=ttjj&product=EFund&Version=1&deviceid=fundx';
    FundLog.i('eastmoney valuation GET $url');
    final res = await _dio.get<dynamic>(url);
    FundLog.i(
      'eastmoney valuation status=${res.statusCode} body=${FundParse.clip('${res.data}')}',
    );
    final root = res.data;
    if (root is! Map) return null;
    return Map<String, dynamic>.from(root);
  }

  Future<Map<String, dynamic>?> fetchNavDiagram(String code, String range) async {
    final url =
        'https://fundmobapi.eastmoney.com/FundMApi/FundNetDiagram.ashx'
        '?FCODE=$code&RANGE=$range&deviceid=Wap&plat=Wap&product=EFund&version=2.0.0'
        '&_=${DateTime.now().millisecondsSinceEpoch}';
    FundLog.i('eastmoney nav GET range=$range $url');
    final res = await _dio.get<dynamic>(url);
    final root = res.data;
    if (root is! Map) return null;
    return Map<String, dynamic>.from(root);
  }

  Future<String> fetchLsjzHtml(
    String code, {
    required int page,
    required int perPage,
  }) async {
    final url =
        'https://fundf10.eastmoney.com/F10DataApi.aspx?type=lsjz&code=$code'
        '&page=$page&per=$perPage&sdate=&edate=';
    final res = await _dio.get<String>(
      url,
      options: Options(responseType: ResponseType.plain),
    );
    return res.data ?? '';
  }

  Future<Map<String, dynamic>?> fetchHoldings(String code) async {
    final url =
        'https://fundmobapi.eastmoney.com/FundMNewApi/FundMNInverstPosition'
        '?FCODE=$code&deviceid=Wap&plat=Wap&product=EFund&version=2.0.0'
        '&_=${DateTime.now().millisecondsSinceEpoch}';
    FundLog.i('eastmoney holdings GET $url');
    final res = await _dio.get<dynamic>(url);
    final root = res.data;
    if (root is! Map) return null;
    return Map<String, dynamic>.from(root);
  }

  Future<Map<String, dynamic>?> fetchIntraday(String code) async {
    final url =
        'https://fundmobapi.eastmoney.com/FundMApi/FundVarietieValuationDetail.ashx'
        '?FCODE=$code&deviceid=Wap&plat=Wap&product=EFund&version=2.0.0'
        '&_=${DateTime.now().millisecondsSinceEpoch}';
    final res = await _dio.get<dynamic>(url);
    final root = res.data;
    if (root is! Map) return null;
    return Map<String, dynamic>.from(root);
  }

  Future<Map<String, dynamic>?> fetchQuotes(List<String> secids) async {
    if (secids.isEmpty) return null;
    final url =
        'https://push2.eastmoney.com/api/qt/ulist.np/get'
        '?fltt=2&fields=f2,f3,f12,f14&secids=${secids.join(',')}';
    final res = await _dio.get<dynamic>(url);
    final root = res.data;
    if (root is! Map) return null;
    return Map<String, dynamic>.from(root);
  }
}
