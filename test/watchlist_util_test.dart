import 'package:flutter_test/flutter_test.dart';
import 'package:fund_x/biz/watchlist/util/watchlist_util.dart';
import 'package:fund_x/common/models/fund_models.dart';

void main() {
  test('todayRealtimePnl / estimatedPnl', () {
    expect(WatchlistUtil.todayRealtimePnl(10000, 1.5), closeTo(150, 0.001));
    expect(WatchlistUtil.estimatedPnl(10000, -2), closeTo(-200, 0.001));
    expect(WatchlistUtil.estimatedPnl(null, 1), isNull);
    expect(WatchlistUtil.estimatedPnl(0, 1), isNull);
  });

  test('yesterdayPnl', () {
    expect(WatchlistUtil.yesterdayPnl(10000, 0.8), closeTo(80, 0.001));
    expect(WatchlistUtil.yesterdayPnl(10000, null), isNull);
  });

  test('totalPnl', () {
    expect(WatchlistUtil.totalPnl(12000, 10000), closeTo(2000, 0.001));
    expect(WatchlistUtil.totalPnl(8000, 10000), closeTo(-2000, 0.001));
    expect(WatchlistUtil.totalPnl(10000, null), isNull);
    expect(WatchlistUtil.totalPnl(null, 10000), isNull);
  });

  test('sortedFunds by changeDesc', () {
    final funds = [
      const WatchFund(code: '000001', name: 'A', sortIndex: 0),
      const WatchFund(code: '000002', name: 'B', sortIndex: 1),
    ];
    final valuations = {
      '000001': const FundValuation(
        code: '000001',
        name: 'A',
        navDate: '',
        nav: 1,
        estimatedNav: 1,
        estimatedChangePercent: -1,
        estimateTime: '',
      ),
      '000002': const FundValuation(
        code: '000002',
        name: 'B',
        navDate: '',
        nav: 1,
        estimatedNav: 1,
        estimatedChangePercent: 2,
        estimateTime: '',
      ),
    };
    final sorted = WatchlistUtil.sortedFunds(
      funds: funds,
      valuations: valuations,
      sort: WatchlistSort.changeDesc,
    );
    expect(sorted.map((e) => e.code).toList(), ['000002', '000001']);
  });
}
