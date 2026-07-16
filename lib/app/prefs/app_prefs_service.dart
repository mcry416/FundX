import 'package:sqflite/sqflite.dart';

import '../../biz/watchlist/db/watchlist_database.dart';

/// 应用级偏好（与自选共用 SQLite app_prefs）
class AppPrefsService {
  static const deepseekApiKey = 'deepseek_api_key';
  static const appSkin = 'app_skin';
  static const marketRegion = 'market_region';

  Future<String?> getString(String key) async {
    final db = await WatchlistDatabase.instance();
    final rows = await db.query(
      'app_prefs',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final v = rows.first['value'] as String?;
    if (v == null || v.isEmpty) return null;
    return v;
  }

  Future<void> setString(String key, String value) async {
    final db = await WatchlistDatabase.instance();
    await db.insert(
      'app_prefs',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> remove(String key) async {
    final db = await WatchlistDatabase.instance();
    await db.delete('app_prefs', where: 'key = ?', whereArgs: [key]);
  }

  Future<String?> loadDeepseekApiKey() => getString(deepseekApiKey);

  Future<void> saveDeepseekApiKey(String? key) async {
    final trimmed = key?.trim() ?? '';
    if (trimmed.isEmpty) {
      await remove(deepseekApiKey);
    } else {
      await setString(deepseekApiKey, trimmed);
    }
  }

  Future<String?> loadAppSkin() => getString(appSkin);

  Future<void> saveAppSkin(String id) => setString(appSkin, id);

  Future<String?> loadMarketRegion() => getString(marketRegion);

  Future<void> saveMarketRegion(String id) => setString(marketRegion, id);
}
