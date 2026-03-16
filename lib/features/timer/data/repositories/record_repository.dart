import 'package:sqflite/sqflite.dart';

import '../../../../core/database/database_helper.dart';
import '../models/focus_record.dart';

class RecordRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<void> insertRecord(FocusRecord record) async {
    final db = await _dbHelper.database;
    await db.insert('focus_records', record.toMap());
  }

  Future<void> updateRecord(FocusRecord record) async {
    final db = await _dbHelper.database;
    await db.update(
      'focus_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> softDeleteRecord(String id) async {
    final db = await _dbHelper.database;
    await db.update(
      'focus_records',
      {
        'is_deleted': 1,
        'sync_status': 'pending',
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<FocusRecord>> getAllRecords() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'focus_records',
      where: 'is_deleted = 0',
      orderBy: 'start_time DESC',
    );
    return maps.map((map) => FocusRecord.fromMap(map)).toList();
  }
  
  // 查询当天的完成情况汇总
  Future<Map<String, dynamic>> getTodaySummary() async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    
    // 查询完成番茄数 (排除已删除)
    final countResult = await db.rawQuery(
      "SELECT COUNT(*) as count FROM focus_records WHERE is_deleted = 0 AND status IN ('completed', 'interrupted') AND start_time >= ?",
      [startOfDay]
    );
    
    // 查询累计专注总时长 (排除已删除)
    final durationResult = await db.rawQuery(
      "SELECT SUM(duration_actual) as duration FROM focus_records WHERE is_deleted = 0 AND status IN ('completed', 'interrupted') AND start_time >= ?",
      [startOfDay]
    );

    int count = Sqflite.firstIntValue(countResult) ?? 0;
    int durationSecs = durationResult.isNotEmpty ? (durationResult.first['duration'] as int? ?? 0) : 0;

    return {
      'count': count,
      'durationSeconds': durationSecs,
    };
  }

  // 查询热力图所需数据
  Future<Map<DateTime, int>> getHeatmapData(DateTime startDate, DateTime endDate) async {
    final db = await _dbHelper.database;
    final startMs = startDate.millisecondsSinceEpoch;
    final endMs = endDate.millisecondsSinceEpoch;

    final results = await db.rawQuery('''
      SELECT start_time 
      FROM focus_records 
      WHERE is_deleted = 0 AND status IN ('completed', 'interrupted') AND start_time >= ? AND start_time <= ?
    ''', [startMs, endMs]);

    final Map<DateTime, int> heatData = {};

    for (var row in results) {
      final timestamp = row['start_time'] as int;
      final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final normalizedDate = DateTime(date.year, date.month, date.day);

      heatData[normalizedDate] = (heatData[normalizedDate] ?? 0) + 1;
    }

    return heatData;
  }

  // 按时间段查询汇总（周/月）
  Future<Map<String, dynamic>> getPeriodSummary(DateTime start, DateTime end) async {
    final db = await _dbHelper.database;
    final startMs = start.millisecondsSinceEpoch;
    final endMs = end.millisecondsSinceEpoch;

    final countResult = await db.rawQuery(
      "SELECT COUNT(*) as count FROM focus_records WHERE is_deleted = 0 AND status IN ('completed', 'interrupted') AND start_time >= ? AND start_time <= ?",
      [startMs, endMs]
    );

    final durationResult = await db.rawQuery(
      "SELECT SUM(duration_actual) as duration FROM focus_records WHERE is_deleted = 0 AND status IN ('completed', 'interrupted') AND start_time >= ? AND start_time <= ?",
      [startMs, endMs]
    );

    // 最长连续专注天数
    final dayResults = await db.rawQuery(
      "SELECT DISTINCT DATE(start_time / 1000, 'unixepoch', 'localtime') as day FROM focus_records WHERE is_deleted = 0 AND status IN ('completed', 'interrupted') AND start_time >= ? AND start_time <= ? ORDER BY day",
      [startMs, endMs]
    );

    int streak = _calcLongestStreak(dayResults.map((r) => r['day'] as String).toList());
    int count = Sqflite.firstIntValue(countResult) ?? 0;
    int durationSecs = durationResult.isNotEmpty ? (durationResult.first['duration'] as int? ?? 0) : 0;

    return {
      'count': count,
      'durationSeconds': durationSecs,
      'avgPerDay': dayResults.isEmpty ? 0.0 : count / dayResults.length,
      'longestStreak': streak,
    };
  }

  // 每日计数（适合条形图）
  Future<List<Map<String, dynamic>>> getDailyBarData(DateTime start, DateTime end) async {
    final db = await _dbHelper.database;
    final startMs = start.millisecondsSinceEpoch;
    final endMs = end.millisecondsSinceEpoch;

    final results = await db.rawQuery(
      "SELECT DATE(start_time / 1000, 'unixepoch', 'localtime') as day, COUNT(*) as count FROM focus_records WHERE is_deleted = 0 AND status IN ('completed', 'interrupted') AND start_time >= ? AND start_time <= ? GROUP BY day ORDER BY day",
      [startMs, endMs]
    );

    return results.map((r) => {'day': r['day'] as String, 'count': r['count'] as int}).toList();
  }

  // 获取特定时间段内的原始记录
  Future<List<FocusRecord>> getRecordsBetween(DateTime start, DateTime end, {List<String> statuses = const ['completed']}) async {
    final db = await _dbHelper.database;
    final startMs = start.millisecondsSinceEpoch;
    final endMs = end.millisecondsSinceEpoch;

    String whereClause = 'is_deleted = 0 AND start_time >= ? AND start_time <= ?';
    List<dynamic> whereArgs = [startMs, endMs];

    if (statuses.isNotEmpty) {
      whereClause += ' AND status IN (${List.filled(statuses.length, '?').join(', ')})';
      whereArgs.addAll(statuses);
    }

    final maps = await db.query(
      'focus_records',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'start_time ASC',
    );
    
    return maps.map((map) => FocusRecord.fromMap(map)).toList();
  }

  // 获取带任务标题的记录
  Future<List<Map<String, dynamic>>> getRecordsWithTasksBetween(DateTime start, DateTime end) async {
    final db = await _dbHelper.database;
    final startMs = start.millisecondsSinceEpoch;
    final endMs = end.millisecondsSinceEpoch;

    final results = await db.rawQuery('''
      SELECT r.*, t.title as task_title, h.name as habit_name
      FROM focus_records r
      LEFT JOIN tasks t ON r.task_id = t.id
      LEFT JOIN habits h ON r.habit_id = h.id
      WHERE r.is_deleted = 0 AND r.start_time >= ? AND r.start_time <= ?
      ORDER BY r.start_time DESC
    ''', [startMs, endMs]);
    
    return results;
  }

  int _calcLongestStreak(List<String> sortedDays) {
    if (sortedDays.isEmpty) return 0;
    int longest = 1;
    int current = 1;
    for (int i = 1; i < sortedDays.length; i++) {
        try {
          final prev = DateTime.parse(sortedDays[i - 1]);
          final curr = DateTime.parse(sortedDays[i]);
          if (curr.difference(prev).inDays == 1) {
            current++;
            if (current > longest) longest = current;
          } else {
            current = 1;
          }
        } catch (e) {
          continue;
        }
    }
    return longest;
  }
}
