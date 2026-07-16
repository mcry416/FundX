import '../../../common/models/fund_models.dart';
import '../util/watchlist_util.dart';

class WatchlistState {
  const WatchlistState({
    required this.funds,
    required this.groups,
    required this.selectedGroupId,
    required this.valuations,
    required this.loadingCodes,
    required this.errors,
    required this.ready,
    required this.refreshing,
    required this.displayMode,
    required this.sort,
    this.yesterdayChangePercents = const {},
  });

  factory WatchlistState.initial() => const WatchlistState(
        funds: [],
        groups: [WatchGroup.defaultGroup],
        selectedGroupId: WatchGroup.allId,
        valuations: {},
        loadingCodes: {},
        errors: {},
        ready: false,
        refreshing: false,
        displayMode: WatchlistDisplayMode.nav,
        sort: WatchlistSort.manual,
      );

  final List<WatchFund> funds;
  final List<WatchGroup> groups;
  final String selectedGroupId;
  final Map<String, FundValuation> valuations;
  final Set<String> loadingCodes;
  final Map<String, String> errors;
  final bool ready;
  final bool refreshing;
  final WatchlistDisplayMode displayMode;
  final WatchlistSort sort;

  /// 最近已公布净值日涨跌幅%（按基金）
  final Map<String, double> yesterdayChangePercents;

  FundValuation? valuationOf(String code) => valuations[code];
  bool isLoading(String code) => loadingCodes.contains(code);
  String? errorOf(String code) => errors[code];
  double? yesterdayChangeOf(String code) => yesterdayChangePercents[code];

  WatchFund? fundOf(String code) {
    for (final f in funds) {
      if (f.code == code) return f;
    }
    return null;
  }

  WatchGroup? groupOf(String id) {
    for (final g in groups) {
      if (g.id == id) return g;
    }
    return null;
  }

  /// 当前 Tab 下的基金（再经排序）
  List<WatchFund> get visibleFunds {
    final filtered = selectedGroupId == WatchGroup.allId
        ? funds
        : funds.where((f) => f.groupId == selectedGroupId).toList();
    return WatchlistUtil.sortedFunds(
      funds: filtered,
      valuations: valuations,
      sort: sort,
      yesterdayChangePercents: yesterdayChangePercents,
    );
  }

  bool get canReorder => sort == WatchlistSort.manual && visibleFunds.length > 1;

  /// 新增基金默认落入的分组（「全部」时写到默认组）
  String get targetGroupIdForAdd =>
      selectedGroupId == WatchGroup.allId ? WatchGroup.defaultId : selectedGroupId;

  double? get totalTodayRealtimePnl {
    double sum = 0;
    var any = false;
    for (final f in funds) {
      final pnl = WatchlistUtil.todayRealtimePnl(
        f.positionAmount,
        valuations[f.code]?.estimatedChangePercent,
      );
      if (pnl == null) continue;
      sum += pnl;
      any = true;
    }
    return any ? sum : null;
  }

  double? get totalYesterdayPnl {
    double sum = 0;
    var any = false;
    for (final f in funds) {
      final pnl = WatchlistUtil.yesterdayPnl(
        f.positionAmount,
        yesterdayChangePercents[f.code],
      );
      if (pnl == null) continue;
      sum += pnl;
      any = true;
    }
    return any ? sum : null;
  }

  double? get totalPnlSum {
    double sum = 0;
    var any = false;
    for (final f in funds) {
      final pnl = WatchlistUtil.totalPnl(f.positionAmount, f.costAmount);
      if (pnl == null) continue;
      sum += pnl;
      any = true;
    }
    return any ? sum : null;
  }

  /// 兼容旧调用
  double? get totalEstimatedPnl => totalTodayRealtimePnl;

  WatchlistState copyWith({
    List<WatchFund>? funds,
    List<WatchGroup>? groups,
    String? selectedGroupId,
    Map<String, FundValuation>? valuations,
    Set<String>? loadingCodes,
    Map<String, String>? errors,
    bool? ready,
    bool? refreshing,
    WatchlistDisplayMode? displayMode,
    WatchlistSort? sort,
    Map<String, double>? yesterdayChangePercents,
  }) {
    return WatchlistState(
      funds: funds ?? this.funds,
      groups: groups ?? this.groups,
      selectedGroupId: selectedGroupId ?? this.selectedGroupId,
      valuations: valuations ?? this.valuations,
      loadingCodes: loadingCodes ?? this.loadingCodes,
      errors: errors ?? this.errors,
      ready: ready ?? this.ready,
      refreshing: refreshing ?? this.refreshing,
      displayMode: displayMode ?? this.displayMode,
      sort: sort ?? this.sort,
      yesterdayChangePercents:
          yesterdayChangePercents ?? this.yesterdayChangePercents,
    );
  }
}
