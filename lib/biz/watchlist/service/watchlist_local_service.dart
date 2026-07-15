import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../common/models/fund_models.dart';
import '../../../common/util/fund_log.dart';

/// 自选本地持久化解析
class WatchlistLocalService {
  static const storageKey = 'watch_funds_v1';

  Future<List<WatchFund>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return const [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .whereType<Map>()
        .map((e) => WatchFund.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> save(List<WatchFund> funds) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(funds.map((f) => f.toJson()).toList());
    await prefs.setString(storageKey, encoded);
    FundLog.i('watchlist local saved count=${funds.length}');
  }
}
