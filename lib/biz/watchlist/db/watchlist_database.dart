import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// 自选库单例：funds + groups + prefs
class WatchlistDatabase {
  WatchlistDatabase._();

  static Database? _db;

  static Future<Database> instance() async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    final path = p.join(dir, 'fund_x.db');
    _db = await openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
CREATE TABLE watch_groups (
  id TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL,
  sort_index INTEGER NOT NULL DEFAULT 0
)
''');
        await db.execute('''
CREATE TABLE watch_funds (
  code TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL,
  position_amount REAL,
  cost_amount REAL,
  sort_index INTEGER NOT NULL DEFAULT 0,
  group_id TEXT NOT NULL DEFAULT 'default'
)
''');
        await db.execute('''
CREATE TABLE app_prefs (
  key TEXT PRIMARY KEY NOT NULL,
  value TEXT NOT NULL
)
''');
        await db.insert('watch_groups', {
          'id': 'default',
          'name': '默认',
          'sort_index': 0,
        });
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE watch_funds ADD COLUMN cost_amount REAL',
          );
        }
        if (oldVersion < 3) {
          await db.execute('''
CREATE TABLE IF NOT EXISTS watch_groups (
  id TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL,
  sort_index INTEGER NOT NULL DEFAULT 0
)
''');
          final groups = await db.query('watch_groups', where: 'id = ?', whereArgs: ['default']);
          if (groups.isEmpty) {
            await db.insert('watch_groups', {
              'id': 'default',
              'name': '默认',
              'sort_index': 0,
            });
          }
          // SQLite ALTER ADD COLUMN；已有库补 group_id
          final info = await db.rawQuery('PRAGMA table_info(watch_funds)');
          final hasGroup = info.any((c) => c['name'] == 'group_id');
          if (!hasGroup) {
            await db.execute(
              "ALTER TABLE watch_funds ADD COLUMN group_id TEXT NOT NULL DEFAULT 'default'",
            );
          }
        }
      },
    );
    return _db!;
  }

  /// 测试用
  static Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
