import '../../../common/models/fund_models.dart';

class FundDetailState {
  const FundDetailState({
    required this.loading,
    this.valuation,
    this.intraday = const [],
    this.holdings = const FundHoldingsSnapshot(items: []),
    this.period = ChartPeriod.intraday,
    this.periodPoints = const {},
    this.chartLoading = false,
    this.error,
  });

  factory FundDetailState.initial() => const FundDetailState(loading: true);

  final bool loading;
  final FundValuation? valuation;
  final List<IntradayPoint> intraday;
  final FundHoldingsSnapshot holdings;
  final ChartPeriod period;
  final Map<ChartPeriod, List<NavPoint>> periodPoints;
  final bool chartLoading;
  final String? error;

  List<NavPoint> get activeNavPoints {
    if (period.isIntraday) return const [];
    return periodPoints[period] ?? const [];
  }

  FundDetailState copyWith({
    bool? loading,
    FundValuation? valuation,
    List<IntradayPoint>? intraday,
    FundHoldingsSnapshot? holdings,
    ChartPeriod? period,
    Map<ChartPeriod, List<NavPoint>>? periodPoints,
    bool? chartLoading,
    String? error,
    bool clearError = false,
  }) {
    return FundDetailState(
      loading: loading ?? this.loading,
      valuation: valuation ?? this.valuation,
      intraday: intraday ?? this.intraday,
      holdings: holdings ?? this.holdings,
      period: period ?? this.period,
      periodPoints: periodPoints ?? this.periodPoints,
      chartLoading: chartLoading ?? this.chartLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
