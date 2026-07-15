import '../../../common/models/fund_models.dart';

class FundDetailState {
  const FundDetailState({
    required this.loading,
    this.valuation,
    this.history = const [],
    this.intraday = const [],
    this.error,
  });

  factory FundDetailState.initial() => const FundDetailState(loading: true);

  final bool loading;
  final FundValuation? valuation;
  final List<NavPoint> history;
  final List<IntradayPoint> intraday;
  final String? error;

  FundDetailState copyWith({
    bool? loading,
    FundValuation? valuation,
    List<NavPoint>? history,
    List<IntradayPoint>? intraday,
    String? error,
    bool clearError = false,
  }) {
    return FundDetailState(
      loading: loading ?? this.loading,
      valuation: valuation ?? this.valuation,
      history: history ?? this.history,
      intraday: intraday ?? this.intraday,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
