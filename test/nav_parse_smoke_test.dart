import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fund_x/data/core/fund_parse.dart';
import 'package:fund_x/data/source/eastmoney/eastmoney_client.dart';
import 'package:fund_x/data/source/eastmoney/eastmoney_fund_source.dart';
import 'package:fund_x/data/source/fundgz/fundgz_client.dart';
import 'package:fund_x/data/source/fundgz/fundgz_valuation_source.dart';

void main() {
  test('asJsonMap decodes text/plain style JSON string', () {
    final m = FundParse.asJsonMap('{"Datas":[1,2,3]}');
    expect(m, isNotNull);
    expect((m!['Datas'] as List).length, 3);
  });

  test('fundgz + eastmoney month1 live', () async {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'User-Agent': 'Mozilla/5.0',
          'Referer': 'https://fund.eastmoney.com/',
        },
      ),
    );
    final v = await FundgzValuationSource(FundgzClient(dio)).fetchValuation('005824');
    expect(v.code, '005824');
    expect(v.estimatedNav, greaterThan(0));

    final nav = await EastmoneyFundSource(EastmoneyClient(dio))
        .fetchNavByRange('005824', 'y');
    expect(nav.length, greaterThan(5));
  }, timeout: const Timeout(Duration(seconds: 25)));
}
