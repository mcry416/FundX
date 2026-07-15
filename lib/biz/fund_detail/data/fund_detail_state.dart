import '../../../common/models/fund_models.dart';
import '../../../data/news/models/news_item.dart';

enum FundDetailBottomTab { holdings, news }

class FundDetailState {
  const FundDetailState({
    required this.loading,
    this.valuation,
    this.intraday = const [],
    this.holdings = const FundHoldingsSnapshot(items: []),
    this.period = ChartPeriod.intraday,
    this.periodPoints = const {},
    this.chartLoading = false,
    this.holdingsLoading = false,
    this.error,
    this.bottomTab = FundDetailBottomTab.holdings,
    this.news = const [],
    this.newsLoading = false,
    this.newsError,
    this.yesterdayChangePercent,
  });

  /// 无任何可展示估值时才全屏 loading；有缓存估值则直接出壳
  factory FundDetailState.initial({FundValuation? cachedValuation}) =>
      FundDetailState(
        loading: cachedValuation == null,
        valuation: cachedValuation,
        chartLoading: true,
        holdingsLoading: true,
      );

  final bool loading;
  final FundValuation? valuation;
  final List<IntradayPoint> intraday;
  final FundHoldingsSnapshot holdings;
  final ChartPeriod period;
  final Map<ChartPeriod, List<NavPoint>> periodPoints;
  final bool chartLoading;
  final bool holdingsLoading;
  final String? error;
  final FundDetailBottomTab bottomTab;
  final List<NewsItem> news;
  final bool newsLoading;
  final String? newsError;
  final double? yesterdayChangePercent;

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
    bool? holdingsLoading,
    String? error,
    bool clearError = false,
    FundDetailBottomTab? bottomTab,
    List<NewsItem>? news,
    bool? newsLoading,
    String? newsError,
    bool clearNewsError = false,
    double? yesterdayChangePercent,
  }) {
    return FundDetailState(
      loading: loading ?? this.loading,
      valuation: valuation ?? this.valuation,
      intraday: intraday ?? this.intraday,
      holdings: holdings ?? this.holdings,
      period: period ?? this.period,
      periodPoints: periodPoints ?? this.periodPoints,
      chartLoading: chartLoading ?? this.chartLoading,
      holdingsLoading: holdingsLoading ?? this.holdingsLoading,
      error: clearError ? null : (error ?? this.error),
      bottomTab: bottomTab ?? this.bottomTab,
      news: news ?? this.news,
      newsLoading: newsLoading ?? this.newsLoading,
      newsError: clearNewsError ? null : (newsError ?? this.newsError),
      yesterdayChangePercent:
          yesterdayChangePercent ?? this.yesterdayChangePercent,
    );
  }
}
