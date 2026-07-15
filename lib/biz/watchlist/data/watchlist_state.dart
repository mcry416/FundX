import '../../../common/models/fund_models.dart';
import '../util/watchlist_util.dart';

class WatchlistState {
  const WatchlistState({
    required this.funds,
    required this.valuations,
    required this.loadingCodes,
    required this.errors,
    required this.ready,
    required this.refreshing,
    required this.displayMode,
    required this.sort,
  });

  factory WatchlistState.initial() => const WatchlistState(
        funds: [],
        valuations: {},
        loadingCodes: {},
        errors: {},
        ready: false,
        refreshing: false,
        displayMode: WatchlistDisplayMode.nav,
        sort: WatchlistSort.manual,
      );

  final List<WatchFund> funds;
  final Map<String, FundValuation> valuations;
  final Set<String> loadingCodes;
  final Map<String, String> errors;
  final bool ready;
  final bool refreshing;
  final WatchlistDisplayMode displayMode;
  final WatchlistSort sort;

  FundValuation? valuationOf(String code) => valuations[code];
  bool isLoading(String code) => loadingCodes.contains(code);
  String? errorOf(String code) => errors[code];

  WatchFund? fundOf(String code) {
    for (final f in funds) {
      if (f.code == code) return f;
    }
    return null;
  }

  List<WatchFund> get visibleFunds => WatchlistUtil.sortedFunds(
        funds: funds,
        valuations: valuations,
        sort: sort,
      );

  /// 有持仓的合计估算盈亏
  double? get totalEstimatedPnl {
    double sum = 0;
    var any = false;
    for (final f in funds) {
      final pnl = WatchlistUtil.estimatedPnl(
        f.positionAmount,
        valuations[f.code]?.estimatedChangePercent,
      );
      if (pnl == null) continue;
      sum += pnl;
      any = true;
    }
    return any ? sum : null;
  }

  WatchlistState copyWith({
    List<WatchFund>? funds,
    Map<String, FundValuation>? valuations,
    Set<String>? loadingCodes,
    Map<String, String>? errors,
    bool? ready,
    bool? refreshing,
    WatchlistDisplayMode? displayMode,
    WatchlistSort? sort,
  }) {
    return WatchlistState(
      funds: funds ?? this.funds,
      valuations: valuations ?? this.valuations,
      loadingCodes: loadingCodes ?? this.loadingCodes,
      errors: errors ?? this.errors,
      ready: ready ?? this.ready,
      refreshing: refreshing ?? this.refreshing,
      displayMode: displayMode ?? this.displayMode,
      sort: sort ?? this.sort,
    );
  }
}
