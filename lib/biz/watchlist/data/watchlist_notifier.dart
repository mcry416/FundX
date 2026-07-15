import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/models/fund_models.dart';
import '../../../common/util/fund_log.dart';
import '../../../data/core/fund_data_exception.dart';
import '../../../data/providers.dart';
import '../service/watchlist_local_service.dart';
import '../service/watchlist_remote_service.dart';
import '../util/watchlist_util.dart';
import 'watchlist_state.dart';

final watchlistLocalServiceProvider = Provider<WatchlistLocalService>((ref) {
  return WatchlistLocalService();
});

final watchlistRemoteServiceProvider = Provider<WatchlistRemoteService>((ref) {
  return WatchlistRemoteService(ref.watch(fundRepositoryProvider));
});

final watchlistProvider =
    NotifierProvider<WatchlistNotifier, WatchlistState>(WatchlistNotifier.new);

class WatchlistNotifier extends Notifier<WatchlistState> {
  WatchlistLocalService get _local => ref.read(watchlistLocalServiceProvider);
  WatchlistRemoteService get _remote => ref.read(watchlistRemoteServiceProvider);

  @override
  WatchlistState build() {
    Future.microtask(load);
    return WatchlistState.initial();
  }

  Future<void> load() async {
    FundLog.i('watchlist load start');
    final funds = await _local.load();
    state = state.copyWith(funds: funds, ready: true);
    FundLog.i('watchlist load done count=${funds.length}');
    if (funds.isNotEmpty) {
      await refreshAll();
    }
  }

  Future<void> addFund(String rawCode) async {
    final error = WatchlistUtil.validateFundCode(rawCode);
    if (error != null) {
      throw FundApiException(error);
    }
    final code = WatchlistUtil.normalizeCode(rawCode);
    FundLog.i('addFund start code=$code existing=${state.funds.map((e) => e.code).toList()}');

    if (state.funds.any((f) => f.code == code)) {
      throw FundApiException('基金 $code 已在自选中');
    }

    try {
      final valuation = await _remote.fetchValuation(code);
      final funds = [
        ...state.funds,
        WatchFund(code: valuation.code, name: valuation.name),
      ];
      final valuations = Map<String, FundValuation>.from(state.valuations)
        ..[valuation.code] = valuation;
      final errors = Map<String, String>.from(state.errors)..remove(valuation.code);

      state = state.copyWith(funds: funds, valuations: valuations, errors: errors);
      await _local.save(funds);
      FundLog.i('addFund success code=${valuation.code} name=${valuation.name}');
    } catch (e, st) {
      FundLog.e('addFund failed code=$code', error: e, stack: st);
      rethrow;
    }
  }

  Future<void> removeFund(String code) async {
    final funds = state.funds.where((f) => f.code != code).toList();
    final valuations = Map<String, FundValuation>.from(state.valuations)..remove(code);
    final errors = Map<String, String>.from(state.errors)..remove(code);
    state = state.copyWith(funds: funds, valuations: valuations, errors: errors);
    await _local.save(funds);
  }

  Future<void> refreshAll() async {
    if (state.funds.isEmpty) return;
    state = state.copyWith(refreshing: true);
    try {
      await Future.wait(state.funds.map((f) => _refreshOne(f.code)));
    } finally {
      state = state.copyWith(refreshing: false);
    }
  }

  Future<void> _refreshOne(String code) async {
    final loading = {...state.loadingCodes, code};
    state = state.copyWith(loadingCodes: loading);
    try {
      final v = await _remote.fetchValuation(code);
      final valuations = Map<String, FundValuation>.from(state.valuations)..[code] = v;
      final errors = Map<String, String>.from(state.errors)..remove(code);
      var funds = state.funds;
      final idx = funds.indexWhere((f) => f.code == code);
      if (idx >= 0 && funds[idx].name != v.name) {
        funds = [...funds];
        funds[idx] = WatchFund(code: v.code, name: v.name);
        await _local.save(funds);
      }
      state = state.copyWith(
        funds: funds,
        valuations: valuations,
        errors: errors,
        loadingCodes: {...state.loadingCodes}..remove(code),
      );
    } catch (e) {
      state = state.copyWith(
        errors: {...state.errors, code: e.toString()},
        loadingCodes: {...state.loadingCodes}..remove(code),
      );
    }
  }
}
