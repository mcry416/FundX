import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:fund_x/data/core/fund_data_exception.dart';
import 'package:fund_x/data/repository/fund_repository.dart';
import 'package:fund_x/data/source/eastmoney/eastmoney_client.dart';
import 'package:fund_x/data/source/eastmoney/eastmoney_fund_source.dart';
import 'package:fund_x/data/source/fundgz/fundgz_client.dart';
import 'package:fund_x/data/source/fundgz/fundgz_valuation_source.dart';
import 'package:fund_x/data/source/sina/sina_client.dart';
import 'package:fund_x/data/source/sina/sina_fund_source.dart';

FundRepository _buildRepo() {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  final eastmoney = EastmoneyFundSource(EastmoneyClient(dio));
  return FundRepository(
    fundgz: FundgzValuationSource(FundgzClient(dio)),
    sina: SinaFundSource(SinaClient(dio), nameEnricher: eastmoney),
    eastmoney: eastmoney,
  );
}

void main() {
  final repo = _buildRepo();

  test('rejects invalid fund codes', () {
    expect(() => repo.fetchValuation('12'), throwsA(isA<FundDataException>()));
    expect(() => repo.fetchValuation('abcdef'), throwsA(isA<FundDataException>()));
  });

  test('fetch live valuation for 110022', () async {
    final v = await repo.fetchValuation('110022');
    expect(v.code, '110022');
    expect(v.name.isNotEmpty, isTrue);
    expect(v.nav, greaterThan(0));
    expect(v.estimatedNav, greaterThan(0));
  }, timeout: const Timeout(Duration(seconds: 20)));

  test('fetch nav history for 110022', () async {
    final points = await repo.fetchNavHistory('110022', pages: 1, perPage: 10);
    expect(points.length, greaterThanOrEqualTo(3));
    expect(
      points.first.date.isBefore(points.last.date) ||
          points.first.date.isAtSameMomentAs(points.last.date),
      isTrue,
    );
  }, timeout: const Timeout(Duration(seconds: 20)));

  test('fetch intraday series for 110022', () async {
    final points = await repo.fetchIntraday('110022');
    expect(points, isA<List>());
    if (points.isNotEmpty) {
      expect(points.first.value, greaterThan(0));
      expect(points.first.time.contains(':'), isTrue);
    }
  }, timeout: const Timeout(Duration(seconds: 20)));
}
