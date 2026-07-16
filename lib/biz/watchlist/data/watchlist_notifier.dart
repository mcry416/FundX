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
    await _local.ensureDefaultGroup();
    final funds = await _local.loadFunds();
    final groups = await _local.loadGroups();
    final displayMode = await _local.loadDisplayMode();
    final sort = await _local.loadSort();
    var selectedGroupId = await _local.loadSelectedGroupId();
    if (selectedGroupId != WatchGroup.allId &&
        !groups.any((g) => g.id == selectedGroupId)) {
      selectedGroupId = WatchGroup.allId;
    }
    state = state.copyWith(
      funds: funds,
      groups: groups,
      selectedGroupId: selectedGroupId,
      displayMode: displayMode,
      sort: sort,
      ready: true,
    );
    FundLog.i('watchlist load done funds=${funds.length} groups=${groups.length}');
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
      final nextIndex = state.funds.isEmpty
          ? 0
          : state.funds.map((e) => e.sortIndex).reduce((a, b) => a > b ? a : b) + 1;
      final fund = WatchFund(
        code: valuation.code,
        name: valuation.name,
        sortIndex: nextIndex,
        groupId: state.targetGroupIdForAdd,
      );
      final funds = [...state.funds, fund];
      final valuations = Map<String, FundValuation>.from(state.valuations)
        ..[valuation.code] = valuation;
      final errors = Map<String, String>.from(state.errors)..remove(valuation.code);

      state = state.copyWith(funds: funds, valuations: valuations, errors: errors);
      await _local.saveFunds(funds);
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
    final yesterday = Map<String, double>.from(state.yesterdayChangePercents)
      ..remove(code);
    state = state.copyWith(
      funds: funds,
      valuations: valuations,
      errors: errors,
      yesterdayChangePercents: yesterday,
    );
    await _local.deleteFund(code);
  }

  Future<void> updatePosition(
    String code, {
    double? positionAmount,
    double? costAmount,
    bool clear = false,
  }) async {
    final idx = state.funds.indexWhere((f) => f.code == code);
    if (idx < 0) return;
    final funds = [...state.funds];
    if (clear) {
      funds[idx] = funds[idx].copyWith(clearPosition: true, clearCost: true);
    } else {
      funds[idx] = funds[idx].copyWith(
        positionAmount: positionAmount,
        costAmount: costAmount,
        clearPosition: positionAmount == null || positionAmount <= 0,
        clearCost: costAmount == null || costAmount <= 0,
      );
    }
    state = state.copyWith(funds: funds);
    await _local.saveFunds(funds);
    FundLog.i(
      'updatePosition code=$code position=$positionAmount cost=$costAmount clear=$clear',
    );
    if (!clear && funds[idx].hasPosition) {
      Future.microtask(() => _refreshYesterdayChange(code));
    }
  }

  Future<void> setDisplayMode(WatchlistDisplayMode mode) async {
    if (state.displayMode == mode) return;
    state = state.copyWith(displayMode: mode);
    await _local.saveDisplayMode(mode);
  }

  Future<void> setSort(WatchlistSort sort) async {
    if (state.sort == sort) return;
    state = state.copyWith(sort: sort);
    await _local.saveSort(sort);
  }

  Future<void> selectGroup(String groupId) async {
    if (state.selectedGroupId == groupId) return;
    state = state.copyWith(selectedGroupId: groupId);
    await _local.saveSelectedGroupId(groupId);
  }

  Future<void> createGroup(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw FundApiException('分组名称不能为空');
    if (state.groups.any((g) => g.name == trimmed)) {
      throw FundApiException('分组「$trimmed」已存在');
    }
    final nextIndex = state.groups.isEmpty
        ? 0
        : state.groups.map((e) => e.sortIndex).reduce((a, b) => a > b ? a : b) + 1;
    final group = WatchGroup(
      id: 'g_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      sortIndex: nextIndex,
    );
    final groups = [...state.groups, group];
    state = state.copyWith(groups: groups, selectedGroupId: group.id);
    await _local.upsertGroup(group);
    await _local.saveSelectedGroupId(group.id);
  }

  Future<void> renameGroup(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw FundApiException('分组名称不能为空');
    final idx = state.groups.indexWhere((g) => g.id == id);
    if (idx < 0) return;
    if (state.groups.any((g) => g.id != id && g.name == trimmed)) {
      throw FundApiException('分组「$trimmed」已存在');
    }
    final groups = [...state.groups];
    groups[idx] = groups[idx].copyWith(name: trimmed);
    state = state.copyWith(groups: groups);
    await _local.upsertGroup(groups[idx]);
  }

  Future<void> deleteGroup(String id) async {
    if (id == WatchGroup.defaultId) {
      throw FundApiException('默认分组不可删除');
    }
    final groups = state.groups.where((g) => g.id != id).toList();
    final funds = [
      for (final f in state.funds)
        f.groupId == id ? f.copyWith(groupId: WatchGroup.defaultId) : f,
    ];
    final selected = state.selectedGroupId == id
        ? WatchGroup.allId
        : state.selectedGroupId;
    state = state.copyWith(
      groups: groups,
      funds: funds,
      selectedGroupId: selected,
    );
    await _local.deleteGroup(id);
    await _local.saveFunds(funds);
    await _local.saveSelectedGroupId(selected);
  }

  Future<void> moveFundToGroup(String code, String groupId) async {
    final idx = state.funds.indexWhere((f) => f.code == code);
    if (idx < 0) return;
    if (!state.groups.any((g) => g.id == groupId)) return;
    if (state.funds[idx].groupId == groupId) return;
    final funds = [...state.funds];
    funds[idx] = funds[idx].copyWith(groupId: groupId);
    state = state.copyWith(funds: funds);
    await _local.saveFunds(funds);
  }

  /// 手动排序下拖拽：按当前可见列表重写 sortIndex
  Future<void> reorderVisible(int oldIndex, int newIndex) async {
    if (state.sort != WatchlistSort.manual) return;
    final visible = [...state.visibleFunds];
    if (oldIndex < 0 || oldIndex >= visible.length) return;
    if (newIndex < 0) return;
    var target = newIndex;
    if (target > oldIndex) target -= 1;
    if (target >= visible.length) target = visible.length - 1;
    final item = visible.removeAt(oldIndex);
    visible.insert(target, item);

    final order = <String, int>{
      for (var i = 0; i < visible.length; i++) visible[i].code: i,
    };
    // 当前 Tab 外的基金排在后面，保持相对顺序
    final others = state.funds.where((f) => !order.containsKey(f.code)).toList()
      ..sort((a, b) => a.sortIndex.compareTo(b.sortIndex));
    var next = visible.length;
    for (final f in others) {
      order[f.code] = next++;
    }

    final funds = [
      for (final f in state.funds) f.copyWith(sortIndex: order[f.code] ?? f.sortIndex),
    ];
    state = state.copyWith(funds: funds);
    await _local.saveFunds(funds);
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
        funds[idx] = funds[idx].copyWith(name: v.name);
        await _local.saveFunds(funds);
      }
      state = state.copyWith(
        funds: funds,
        valuations: valuations,
        errors: errors,
        loadingCodes: {...state.loadingCodes}..remove(code),
      );
      if (idx >= 0 && funds[idx].hasPosition) {
        await _refreshYesterdayChange(code);
      }
    } catch (e) {
      state = state.copyWith(
        errors: {...state.errors, code: e.toString()},
        loadingCodes: {...state.loadingCodes}..remove(code),
      );
    }
  }

  Future<void> _refreshYesterdayChange(String code) async {
    try {
      final chg = await _remote.fetchYesterdayChangePercent(code);
      if (chg == null) return;
      final map = Map<String, double>.from(state.yesterdayChangePercents)
        ..[code] = chg;
      state = state.copyWith(yesterdayChangePercents: map);
    } catch (e, st) {
      FundLog.e('yesterday change failed code=$code', error: e, stack: st);
    }
  }
}
