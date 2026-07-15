import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/models/fund_models.dart';
import '../../../common/util/fund_log.dart';
import '../../../data/core/fund_data_exception.dart';
import '../service/fund_detail_service.dart';
import 'fund_detail_state.dart';

final fundDetailProvider = NotifierProvider.autoDispose
    .family<FundDetailNotifier, FundDetailState, String>(FundDetailNotifier.new);

class FundDetailNotifier extends Notifier<FundDetailState> {
  FundDetailNotifier(this.code);

  final String code;

  FundDetailService get _service => ref.read(fundDetailServiceProvider);

  @override
  FundDetailState build() {
    Future.microtask(load);
    return FundDetailState.initial();
  }

  Future<void> load() async {
    FundLog.i('fundDetail load code=$code');
    state = state.copyWith(loading: true, clearError: true);
    try {
      final data = await _service.fetchBootstrap(code);
      state = FundDetailState(
        loading: false,
        valuation: data.valuation,
        intraday: data.intraday,
        holdings: data.holdings,
        period: ChartPeriod.intraday,
        periodPoints: {
          ChartPeriod.month1: data.month1,
        },
        bottomTab: state.bottomTab,
        news: state.news,
        newsLoading: false,
        yesterdayChangePercent: state.yesterdayChangePercent,
      );
      FundLog.i(
        'fundDetail load ok intraday=${data.intraday.length} '
        'holdings=${data.holdings.items.length} month1=${data.month1.length}',
      );
      Future.microtask(loadNews);
      Future.microtask(_loadYesterdayChange);
    } catch (e, st) {
      FundLog.e('fundDetail load failed', error: e, stack: st);
      state = FundDetailState(
        loading: false,
        error: e is FundApiException ? e.message : e.toString(),
        bottomTab: state.bottomTab,
      );
    }
  }

  Future<void> _loadYesterdayChange() async {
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
