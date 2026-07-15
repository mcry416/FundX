import '../../../common/models/fund_models.dart';

class WatchlistState {
  const WatchlistState({
    required this.funds,
    required this.valuations,
    required this.loadingCodes,
    required this.errors,
    required this.ready,
    required this.refreshing,
  });

  factory WatchlistState.initial() => const WatchlistState(
        funds: [],
        valuations: {},
        loadingCodes: {},
        errors: {},
        ready: false,
        refreshing: false,
      );

  final List<WatchFund> funds;
  final Map<String, FundValuation> valuations;
  final Set<String> loadingCodes;
  final Map<String, String> errors;
  final bool ready;
  final bool refreshing;

  FundValuation? valuationOf(String code) => valuations[code];
  bool isLoading(String code) => loadingCodes.contains(code);
  String? errorOf(String code) => errors[code];

  WatchlistState copyWith({
    List<WatchFund>? funds,
    Map<String, FundValuation>? valuations,
    Set<String>? loadingCodes,
    Map<String, String>? errors,
    bool? ready,
    bool? refreshing,
  }) {
    return WatchlistState(
      funds: funds ?? this.funds,
      valuations: valuations ?? this.valuations,
      loadingCodes: loadingCodes ?? this.loadingCodes,
      errors: errors ?? this.errors,
      ready: ready ?? this.ready,
      refreshing: refreshing ?? this.refreshing,
    );
  }
}
