import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/database_helper.dart';
import '../models/habit_model.dart';
import '../models/habit_log_model.dart';

final habitRepositoryProvider = Provider((ref) => HabitRepository());

class HabitRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // --- Habit CRUD ---

  Future<List<HabitModel>> getActiveHabits() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'habits',
      where: 'is_deleted = 0',
      orderBy: 'created_at ASC',
    );
    return maps.map((map) => HabitModel.fromMap(map)).toList();
  }

  Future<HabitModel?> getHabitById(String id) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'habits',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return HabitModel.fromMap(maps.first);
  }

  Future<void> insertHabit(HabitModel habit) async {
    final db = await _dbHelper.database;
    await db.insert('habits', habit.toMap());
  }

  Future<void> updateHabit(HabitModel habit) async {
    final db = await _dbHelper.database;
    final updatedHabit = habit.copyWith(
      syncStatus: 'pending',
    );
    await db.update(
      'habits',
      updatedHabit.toMap(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  Future<void> softDeleteHabit(String id) async {
    final db = await _dbHelper.database;
    await db.update(
      'habits',
      {
        'is_deleted': 1,
        'sync_status': 'pending',
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<HabitModel>> getDeletedHabits() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'habits',
      where: 'is_deleted = 1',
      orderBy: 'updated_at DESC',
    );
    return maps.map((map) => HabitModel.fromMap(map)).toList();
  }

  Future<void> restoreHabit(String id) async {
    final db = await _dbHelper.database;
    await db.update(
      'habits',
      {
        'is_deleted': 0,
        'sync_status': 'pending',
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }


  // --- Habit Logs ---

  Future<List<HabitLogModel>> getHabitLogs(String habitId) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'habit_logs',
      where: 'habit_id = ? AND is_deleted = 0',
      whereArgs: [habitId],
      orderBy: 'completed_at DESC',
    );
    return maps.map((map) => HabitLogModel.fromMap(map)).toList();
  }

  Future<void> insertHabitLog(HabitLogModel log) async {
    final db = await _dbHelper.database;
    await db.insert('habit_logs', log.toMap());
  }

  Future<List<HabitLogModel>> getLogsForDateRange(DateTime start, DateTime end) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'habit_logs',
      where: 'completed_at >= ? AND completed_at <= ? AND is_deleted = 0',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'completed_at ASC',
    );
    return maps.map((map) => HabitLogModel.fromMap(map)).toList();
  }

  Future<List<HabitLogModel>> getLogsForHabitOnDate(String habitId, DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day).millisecondsSinceEpoch;
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59).millisecondsSinceEpoch;
    
    final db = await _dbHelper.database;
    final maps = await db.query(
      'habit_logs',
      where: 'habit_id = ? AND completed_at >= ? AND completed_at <= ? AND is_deleted = 0',
      whereArgs: [habitId, startOfDay, endOfDay],
    );
    return maps.map((map) => HabitLogModel.fromMap(map)).toList();
  }

  Future<void> deleteHabitLog(String logId) async {
    final db = await _dbHelper.database;
    await db.update(
      'habit_logs',
      {
        'is_deleted': 1,
        'sync_status': 'pending',
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [logId],
    );
  }
}
