import 'dart:convert';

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
    final root = FundParse.asJsonMap(res.data);
    FundLog.i(
      'eastmoney valuation status=${res.statusCode} '
      'body=${FundParse.clip('${res.data}')}',
    );
    return root;
  }

  Future<Map<String, dynamic>?> fetchNavDiagram(String code, String range) async {
    final url =
        'https://fundmobapi.eastmoney.com/FundMApi/FundNetDiagram.ashx'
        '?FCODE=$code&RANGE=$range&deviceid=Wap&plat=Wap&product=EFund&version=2.0.0'
        '&_=${DateTime.now().millisecondsSinceEpoch}';
    FundLog.i('eastmoney nav GET range=$range $url');
    // 东财该接口 Content-Type 常为 text/plain，Dio 不会自动 jsonDecode
    final res = await _dio.get<dynamic>(
      url,
      options: Options(responseType: ResponseType.plain),
    );
    final root = FundParse.asJsonMap(res.data);
    final datas = root?['Datas'];
    FundLog.i(
      'eastmoney nav status=${res.statusCode} '
      'points=${datas is List ? datas.length : 0} '
      'body=${FundParse.clip('${res.data}')}',
    );
    return root;
  }

  Future<String> fetchLsjzHtml(
    String code, {
    required int page,
    required int perPage,
  }) async {
    final url =
        'https://fundf10.eastmoney.com/F10DataApi.aspx?type=lsjz&code=$code'
        '&page=$page&per=$perPage&sdate=&edate=';
    final res = await _dio.get<List<int>>(
      url,
      options: Options(responseType: ResponseType.bytes),
    );
    return utf8.decode(res.data ?? const [], allowMalformed: true);
  }

  Future<Map<String, dynamic>?> fetchHoldings(String code) async {
    final url =
        'https://fundmobapi.eastmoney.com/FundMNewApi/FundMNInverstPosition'
        '?FCODE=$code&deviceid=Wap&plat=Wap&product=EFund&version=2.0.0'
        '&_=${DateTime.now().millisecondsSinceEpoch}';
    FundLog.i('eastmoney holdings GET $url');
    final res = await _dio.get<dynamic>(
      url,
      options: Options(responseType: ResponseType.plain),
    );
    final root = FundParse.asJsonMap(res.data);
    FundLog.i(
      'eastmoney holdings status=${res.statusCode} '
      'body=${FundParse.clip('${res.data}')}',
    );
    return root;
  }

  Future<Map<String, dynamic>?> fetchIntraday(String code) async {
    final url =
        'https://fundmobapi.eastmoney.com/FundMApi/FundVarietieValuationDetail.ashx'
        '?FCODE=$code&deviceid=Wap&plat=Wap&product=EFund&version=2.0.0'
        '&_=${DateTime.now().millisecondsSinceEpoch}';
    final res = await _dio.get<dynamic>(
      url,
      options: Options(responseType: ResponseType.plain),
    );
    return FundParse.asJsonMap(res.data);
  }

  Future<Map<String, dynamic>?> fetchQuotes(List<String> secids) async {
    if (secids.isEmpty) return null;
    final url =
        'https://push2.eastmoney.com/api/qt/ulist.np/get'
        '?fltt=2&fields=f2,f3,f12,f14&secids=${secids.join(',')}';
    final res = await _dio.get<dynamic>(
      url,
      options: Options(responseType: ResponseType.plain),
    );
    return FundParse.asJsonMap(res.data);
  }

  /// 基金名称/代码/拼音联想：`FundSearchAPI.ashx?m=1&key=`
  Future<Map<String, dynamic>?> fetchFundSuggest(String keyword) async {
    final key = Uri.encodeQueryComponent(keyword.trim());
    final url =
        'https://fundsuggest.eastmoney.com/FundSearch/api/FundSearchAPI.ashx'
        '?m=1&key=$key';
    FundLog.i('eastmoney suggest GET $url');
    final res = await _dio.get<dynamic>(
      url,
      options: Options(
        responseType: ResponseType.plain,
        headers: {'Referer': 'https://fund.eastmoney.com/'},
      ),
    );
    final root = FundParse.asJsonMap(res.data);
    final datas = root?['Datas'];
    FundLog.i(
      'eastmoney suggest status=${res.statusCode} '
      'hits=${datas is List ? datas.length : 0}',
    );
    return root;
  }

  /// 全量基金代码表（本地模糊搜索兜底），约 2MB JS
  Future<String> fetchFundCodeCatalogJs() async {
    const url = 'https://fund.eastmoney.com/js/fundcode_search.js';
    FundLog.i('eastmoney catalog GET $url');
    final res = await _dio.get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'Referer': 'https://fund.eastmoney.com/'},
        receiveTimeout: const Duration(seconds: 45),
      ),
    );
    final text = utf8.decode(res.data ?? const [], allowMalformed: true);
    FundLog.i('eastmoney catalog bytes=${res.data?.length ?? 0}');
    return text;
  }
}
