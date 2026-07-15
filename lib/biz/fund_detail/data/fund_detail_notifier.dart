import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/models/fund_models.dart';
import '../../../common/util/fund_log.dart';
import '../../../data/core/fund_data_exception.dart';
import '../../watchlist/data/watchlist_notifier.dart';
import '../service/fund_detail_service.dart';
import 'fund_detail_state.dart';

final fundDetailProvider = NotifierProvider.autoDispose
    .family<FundDetailNotifier, FundDetailState, String>(FundDetailNotifier.new);

class FundDetailNotifier extends Notifier<FundDetailState> {
  FundDetailNotifier(this.code);

  final String code;

  FundDetailService get _service => ref.read(fundDetailServiceProvider);

  int _loadGen = 0;

  @override
  FundDetailState build() {
    // 列表页已有估值 → 详情先进壳，避免白屏转圈
    final cached = ref.read(watchlistProvider).valuationOf(code);
    Future.microtask(() => load(isRefresh: false));
    return FundDetailState.initial(cachedValuation: cached);
  }

  /// [isRefresh] 下拉/按钮刷新时强制跑完整链路；首次进入走分阶段加载
  Future<void> load({bool isRefresh = true}) async {
    final gen = ++_loadGen;
    FundLog.i('fundDetail load code=$code refresh=$isRefresh');

    final hasShell = state.valuation != null;
    state = state.copyWith(
      loading: !hasShell,
      chartLoading: true,
      holdingsLoading: true,
      clearError: true,
    );

    try {
      // 估值 / 分时 / 持仓并行发起，但估值先落地可提前出报价板
      final valuationFut = _service.fetchValuation(code);
      final intradayFut = _service.fetchIntraday(code);
      final holdingsFut = _service.fetchHoldings(code);

      // —— 阶段 1：估值 ——
      try {
        final valuation = await valuationFut;
        if (gen != _loadGen) return;
        state = state.copyWith(
          loading: false,
          valuation: valuation,
        );
      } catch (e, st) {
        FundLog.e('fundDetail valuation failed', error: e, stack: st);
        if (!hasShell) rethrow;
        // 有缓存壳：估值刷新失败不整页挂掉
        if (gen != _loadGen) return;
        state = state.copyWith(loading: false);
      }

      // 让出一帧，先画报价板，再灌图表/持仓，减轻进场卡顿
      await Future<void>.delayed(Duration.zero);
      if (gen != _loadGen) return;

      // —— 阶段 2：分时 + 持仓（不再预拉近1月净值，默认看分时）——
      final secondary = await Future.wait([
        intradayFut.catchError((Object e, StackTrace st) {
          FundLog.e('fundDetail intraday failed', error: e, stack: st);
          return const <IntradayPoint>[];
        }),
        holdingsFut.catchError((Object e, StackTrace st) {
          FundLog.e('fundDetail holdings failed', error: e, stack: st);
          return const FundHoldingsSnapshot(items: []);
        }),
      ]);
      if (gen != _loadGen) return;

      state = state.copyWith(
        loading: false,
        intraday: secondary[0] as List<IntradayPoint>,
        holdings: secondary[1] as FundHoldingsSnapshot,
        chartLoading: false,
        holdingsLoading: false,
      );

      FundLog.i(
        'fundDetail load ok intraday=${state.intraday.length} '
        'holdings=${state.holdings.items.length}',
      );

      // 昨日涨跌 / 新闻：后台轻量补；新闻仅在已切到新闻 Tab 或刷新时拉
      Future.microtask(_loadYesterdayChange);
      if (isRefresh && state.bottomTab == FundDetailBottomTab.news) {
        Future.microtask(loadNews);
      }
    } catch (e, st) {
      if (gen != _loadGen) return;
      FundLog.e('fundDetail load failed', error: e, stack: st);
      state = state.copyWith(
        loading: false,
        chartLoading: false,
        holdingsLoading: false,
        error: e is FundApiException ? e.message : e.toString(),
      );
    }
  }

  Future<void> _loadYesterdayChange() async {
    // 列表页已有昨日涨跌则跳过请求
    final fromList = ref.read(watchlistProvider).yesterdayChangeOf(code);
    if (fromList != null) {
      state = state.copyWith(yesterdayChangePercent: fromList);
      return;
    }
    try {
      final chg = await _service.fetchYesterdayChangePercent(code);
      state = state.copyWith(yesterdayChangePercent: chg);
    } catch (e, st) {
      FundLog.e('fundDetail yesterday change failed', error: e, stack: st);
    }
  }

  Future<void> loadNews() async {
    final name = state.valuation?.name ?? code;
    final holdings = state.holdings.items;
    state = state.copyWith(newsLoading: true, clearNewsError: true);
    try {
      final items = await _service.fetchNews(
        fundCode: code,
        fundName: name,
        holdings: holdings,
      );
      state = state.copyWith(news: items, newsLoading: false);
      FundLog.i('fundDetail news ok count=${items.length}');
    } catch (e, st) {
      FundLog.e('fundDetail news failed', error: e, stack: st);
      state = state.copyWith(
        newsLoading: false,
        newsError: e.toString(),
      );
    }
  }

  void selectBottomTab(FundDetailBottomTab tab) {
    if (state.bottomTab == tab) return;
    state = state.copyWith(bottomTab: tab);
    if (tab == FundDetailBottomTab.news &&
        state.news.isEmpty &&
        !state.newsLoading) {
      Future.microtask(loadNews);
    }
  }

  Future<void> selectPeriod(ChartPeriod period) async {
    if (state.period == period) return;
    state = state.copyWith(period: period);

    if (period.isIntraday) return;
    if (state.periodPoints.containsKey(period)) return;

    state = state.copyWith(chartLoading: true);
    try {
      final points = await _service.fetchChartPoints(code, period);
      final map = Map<ChartPeriod, List<NavPoint>>.from(state.periodPoints)
        ..[period] = points;
      state = state.copyWith(periodPoints: map, chartLoading: false);
      FundLog.i('chart period=${period.label} points=${points.length}');
    } catch (e, st) {
      FundLog.e('chart period load failed ${period.label}', error: e, stack: st);
      state = state.copyWith(chartLoading: false);
    }
  }
}
