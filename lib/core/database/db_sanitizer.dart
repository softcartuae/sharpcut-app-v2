import 'package:sqflite/sqflite.dart';

class DbSanitizer {
  static final Map<String, Set<String>> _columnCache = {};

  /// Clears cached table column metadata (e.g., when a database is recreated).
  static void clearCache() {
    _columnCache.clear();
  }

  /// Filters [data] to include only keys that match actual columns of
  /// [tableName], and converts boolean values to SQLite integers (1/0).
  static Future<Map<String, dynamic>> filterForTable(
    DatabaseExecutor db,
    String tableName,
    Map<String, dynamic> data,
  ) async {
    Set<String>? columns = _columnCache[tableName];
    if (columns == null) {
      final rows = await db.rawQuery('PRAGMA table_info($tableName)');
      columns = rows.map((row) => row['name'] as String).toSet();
      _columnCache[tableName] = columns;
    }

    final sanitized = <String, dynamic>{};
    data.forEach((key, value) {
      if (columns!.contains(key)) {
        sanitized[key] = value is bool ? (value ? 1 : 0) : value;
      }
    });
    return sanitized;
  }
}

