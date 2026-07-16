import 'package:sqflite/sqflite.dart';

import '../../../common/models/fund_models.dart';
import '../../../common/util/fund_log.dart';
import '../db/watchlist_database.dart';

/// 自选本地持久化（SQLite）
class WatchlistLocalService {
  static const _kDisplayMode = 'watchlist_display_mode';
  static const _kSort = 'watchlist_sort';
  static const _kSelectedGroup = 'watchlist_selected_group';

  Future<List<WatchGroup>> loadGroups() async {
    final db = await WatchlistDatabase.instance();
    final rows = await db.query('watch_groups', orderBy: 'sort_index ASC, name ASC');
    if (rows.isEmpty) {
      await ensureDefaultGroup();
      return const [WatchGroup.defaultGroup];
    }
    return rows.map(_groupFromRow).toList();
  }

  Future<void> ensureDefaultGroup() async {
    final db = await WatchlistDatabase.instance();
    final rows = await db.query(
      'watch_groups',
      where: 'id = ?',
      whereArgs: [WatchGroup.defaultId],
      limit: 1,
    );
    if (rows.isEmpty) {
      await db.insert('watch_groups', {
        'id': WatchGroup.defaultId,
        'name': WatchGroup.defaultGroup.name,
        'sort_index': 0,
      });
    }
  }

  Future<void> saveGroups(List<WatchGroup> groups) async {
    final db = await WatchlistDatabase.instance();
    await db.transaction((txn) async {
      await txn.delete('watch_groups');
      for (var i = 0; i < groups.length; i++) {
        final g = groups[i];
        await txn.insert('watch_groups', {
          'id': g.id,
          'name': g.name,
          'sort_index': g.sortIndex != 0 ? g.sortIndex : i,
        });
      }
    });
  }

  Future<void> upsertGroup(WatchGroup group) async {
    final db = await WatchlistDatabase.instance();
    await db.insert(
      'watch_groups',
      {
        'id': group.id,
        'name': group.name,
        'sort_index': group.sortIndex,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteGroup(String id) async {
    if (id == WatchGroup.defaultId) return;
    final db = await WatchlistDatabase.instance();
    await db.transaction((txn) async {
      await txn.update(
        'watch_funds',
        {'group_id': WatchGroup.defaultId},
        where: 'group_id = ?',
        whereArgs: [id],
      );
      await txn.delete('watch_groups', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<WatchFund>> loadFunds() async {
    final db = await WatchlistDatabase.instance();
    final rows = await db.query('watch_funds', orderBy: 'sort_index ASC, code ASC');
    return rows.map(_fromRow).toList();
  }

  Future<void> saveFunds(List<WatchFund> funds) async {
    final db = await WatchlistDatabase.instance();
    await db.transaction((txn) async {
      await txn.delete('watch_funds');
      for (var i = 0; i < funds.length; i++) {
        final f = funds[i];
        await txn.insert('watch_funds', {
          'code': f.code,
          'name': f.name,
          'position_amount': f.positionAmount,
          'cost_amount': f.costAmount,
          'sort_index': f.sortIndex != 0 ? f.sortIndex : i,
          'group_id': f.groupId.isEmpty ? WatchGroup.defaultId : f.groupId,
        });
      }
    });
    FundLog.i('watchlist local saved count=${funds.length}');
  }

  Future<void> upsertFund(WatchFund fund) async {
    final db = await WatchlistDatabase.instance();
    await db.insert(
      'watch_funds',
      {
        'code': fund.code,
        'name': fund.name,
        'position_amount': fund.positionAmount,
        'cost_amount': fund.costAmount,
        'sort_index': fund.sortIndex,
        'group_id': fund.groupId,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteFund(String code) async {
    final db = await WatchlistDatabase.instance();
    await db.delete('watch_funds', where: 'code = ?', whereArgs: [code]);
  }

  Future<WatchlistDisplayMode> loadDisplayMode() async {
    final raw = await _getPref(_kDisplayMode);
    return WatchlistDisplayMode.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => WatchlistDisplayMode.nav,
    );
  }

  Future<void> saveDisplayMode(WatchlistDisplayMode mode) async {
    await _setPref(_kDisplayMode, mode.name);
  }

  Future<WatchlistSort> loadSort() async {
    final raw = await _getPref(_kSort);
    return WatchlistSort.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => WatchlistSort.manual,
    );
  }

  Future<void> saveSort(WatchlistSort sort) async {
    await _setPref(_kSort, sort.name);
  }

  Future<String> loadSelectedGroupId() async {
    return await _getPref(_kSelectedGroup) ?? WatchGroup.allId;
  }

  Future<void> saveSelectedGroupId(String id) async {
    await _setPref(_kSelectedGroup, id);
  }

  Future<String?> _getPref(String key) async {
    final db = await WatchlistDatabase.instance();
    final rows = await db.query(
      'app_prefs',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> _setPref(String key, String value) async {
    final db = await WatchlistDatabase.instance();
    await db.insert(
      'app_prefs',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  WatchFund _fromRow(Map<String, Object?> row) {
    return WatchFund(
      code: row['code']! as String,
      name: row['name']! as String,
      positionAmount: (row['position_amount'] as num?)?.toDouble(),
      costAmount: (row['cost_amount'] as num?)?.toDouble(),
      sortIndex: (row['sort_index'] as int?) ?? 0,
      groupId: (row['group_id'] as String?) ?? WatchGroup.defaultId,
    );
  }

  WatchGroup _groupFromRow(Map<String, Object?> row) {
    return WatchGroup(
      id: row['id']! as String,
      name: row['name']! as String,
      sortIndex: (row['sort_index'] as int?) ?? 0,
    );
  }
}
