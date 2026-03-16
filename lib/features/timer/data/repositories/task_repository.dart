import '../../../../core/database/database_helper.dart';
import '../models/task_model.dart';
import 'package:uuid/uuid.dart';

class TaskRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final _uuid = const Uuid();

  Future<void> insertTask(String title, {int priority = 0}) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final task = TaskModel(
      id: _uuid.v4(),
      title: title,
      priority: priority,
      syncStatus: 'pending',
      createdAt: now,
      updatedAt: now,
    );
    await db.insert('tasks', task.toMap());
  }

  Future<void> updateTask(TaskModel task) async {
    final db = await _dbHelper.database;
    final updatedTask = task.copyWith(
      updatedAt: DateTime.now(),
      syncStatus: 'pending',
    );
    await db.update(
      'tasks',
      updatedTask.toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<void> softDeleteTask(String id) async {
    final db = await _dbHelper.database;
    await db.update(
      'tasks',
      {
        'is_deleted': 1,
        'sync_status': 'pending',
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<TaskModel>> getActiveTasks() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'tasks',
      where: 'is_deleted = 0',
      orderBy: 'priority DESC, updated_at DESC',
    );
    return maps.map((map) => TaskModel.fromMap(map)).toList();
  }

  Future<List<TaskModel>> getDeletedTasks() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'tasks',
      where: 'is_deleted = 1',
      orderBy: 'updated_at DESC',
    );
    return maps.map((map) => TaskModel.fromMap(map)).toList();
  }

  Future<void> restoreTask(String id) async {
    final db = await _dbHelper.database;
    await db.update(
      'tasks',
      {
        'is_deleted': 0,
        'sync_status': 'pending',
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<TaskModel?> getTaskById(String id) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return TaskModel.fromMap(maps.first);
    }
    return null;
  }
}
