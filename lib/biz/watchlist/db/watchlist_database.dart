import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// 自选库单例：funds + prefs
class WatchlistDatabase {
  WatchlistDatabase._();

  static Database? _db;

  static Future<Database> instance() async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    final path = p.join(dir, 'fund_x.db');
    _db = await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
CREATE TABLE watch_funds (
  code TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL,
  position_amount REAL,
  cost_amount REAL,
  sort_index INTEGER NOT NULL DEFAULT 0
)
''');
        await db.execute('''
CREATE TABLE app_prefs (
  key TEXT PRIMARY KEY NOT NULL,
  value TEXT NOT NULL
)
''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE watch_funds ADD COLUMN cost_amount REAL',
          );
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
