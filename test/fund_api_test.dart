import 'package:flutter_test/flutter_test.dart';
import 'package:fund_x/services/fund_api.dart';

void main() {
  final api = FundApi();

  test('rejects invalid fund codes', () {
    expect(() => api.fetchValuation('12'), throwsA(isA<FundApiException>()));
    expect(() => api.fetchValuation('abcdef'), throwsA(isA<FundApiException>()));
  });

  test('fetch live valuation for 110022', () async {
    final v = await api.fetchValuation('110022');
    expect(v.code, '110022');
    expect(v.name.isNotEmpty, isTrue);
    expect(v.nav, greaterThan(0));
    expect(v.estimatedNav, greaterThan(0));
  }, timeout: const Timeout(Duration(seconds: 20)));

  test('fetch nav history for 110022', () async {
    final points = await api.fetchNavHistory('110022', pages: 1, perPage: 10);
    expect(points.length, greaterThanOrEqualTo(3));
    expect(points.first.date.isBefore(points.last.date) || points.first.date.isAtSameMomentAs(points.last.date), isTrue);
  }, timeout: const Timeout(Duration(seconds: 20)));

  test('fetch intraday series for 110022', () async {
    final points = await api.fetchIntraday('110022');
    // 交易时段通常有数据；若休市也可能为空，至少不应抛错
    expect(points, isA<List>());
    if (points.isNotEmpty) {
      expect(points.first.value, greaterThan(0));
      expect(points.first.time.contains(':'), isTrue);
    }
  }, timeout: const Timeout(Duration(seconds: 20)));
}
