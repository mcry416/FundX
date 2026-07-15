import 'dart:io';

import 'package:dio/dio.dart';

import 'fund_log.dart';

/// 区分：App 完全无 DNS / 仅财经域名失败 / 网络正常
class NetworkProbe {
  NetworkProbe({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
                validateStatus: (_) => true,
              ),
            );

  final Dio _dio;

  Future<void> run({String reason = 'manual'}) async {
    FundLog.i('NetworkProbe begin reason=$reason');
    FundLog.i(
      'NetworkProbe env '
      'platform=${Platform.operatingSystem} '
      'ver=${Platform.operatingSystemVersion}',
    );

    const hosts = <String>[
      'www.apple.com',
      'www.baidu.com',
      'fundmobapi.eastmoney.com',
      'stock.finance.sina.com.cn',
      'fundgz.1234567.com.cn',
    ];

    for (final host in hosts) {
      await _lookup(host);
    }

    for (final url in const [
      'https://www.apple.com',
      'https://www.baidu.com',
      'https://fundmobapi.eastmoney.com/',
    ]) {
      await _httpHead(url);
    }

    FundLog.i('NetworkProbe end reason=$reason');
  }

  Future<void> _lookup(String host) async {
    try {
      final list = await InternetAddress.lookup(host);
      final addrs = list.map((e) => '${e.address}/${e.type.name}').join(', ');
      FundLog.i('DNS OK $host -> $addrs');
    } catch (e) {
      FundLog.e('DNS FAIL $host', error: e);
    }
  }

  Future<void> _httpHead(String url) async {
    try {
      final res = await _dio.get<dynamic>(url, options: Options(method: 'GET'));
      FundLog.i('HTTP OK $url status=${res.statusCode}');
    } catch (e) {
      FundLog.e('HTTP FAIL $url', error: e);
    }
  }
}
