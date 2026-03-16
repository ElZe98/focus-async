import '../../../../core/database/database_helper.dart';
import '../models/tag_model.dart';
import '../models/task_tag_model.dart';
import 'package:uuid/uuid.dart';

class TagRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final _uuid = const Uuid();

  // 获取所有未删除的标签
  Future<List<TagModel>> getAllTags() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'tags',
      where: 'is_deleted = 0',
      orderBy: 'name ASC',
    );
    return maps.map((map) => TagModel.fromMap(map)).toList();
  }

  // 获取某个任务关联的所有标签点
  Future<List<TagModel>> getTagsByTaskId(String taskId) async {
    final db = await _dbHelper.database;
    final maps = await db.rawQuery('''
      SELECT t.* FROM tags t
      JOIN task_tags tt ON t.id = tt.tag_id
      WHERE tt.task_id = ? AND tt.is_deleted = 0 AND t.is_deleted = 0
    ''', [taskId]);
    return maps.map((map) => TagModel.fromMap(map)).toList();
  }

  // 创建标签
  Future<TagModel> createTag(String name, {String color = '#757575'}) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final tag = TagModel(
      id: _uuid.v4(),
      name: name,
      color: color,
      syncStatus: 'pending',
      createdAt: now,
      updatedAt: now,
    );
    await db.insert('tags', tag.toMap());
    return tag;
  }

  // 修改标签
  Future<void> updateTag(TagModel tag) async {
    final db = await _dbHelper.database;
    final updatedTag = tag.copyWith(
      updatedAt: DateTime.now(),
      syncStatus: 'pending',
    );
    await db.update(
      'tags',
      updatedTag.toMap(),
      where: 'id = ?',
      whereArgs: [tag.id],
    );
  }

  // 软删标签 (同时也要处理关联关系)
  Future<void> softDeleteTag(String id) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.update(
        'tags',
        {'is_deleted': 1, 'sync_status': 'pending', 'updated_at': now},
        where: 'id = ?',
        whereArgs: [id],
      );
      // 级联标记关联关系为已删除
      await txn.update(
        'task_tags',
        {'is_deleted': 1, 'sync_status': 'pending', 'updated_at': now},
        where: 'tag_id = ?',
        whereArgs: [id],
      );
    });
  }

  // 建立任务与标签的关联
  Future<void> linkTagToTask(String taskId, String tagId) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    
    // 检查是否已经存在（包括已软删的）
    final existing = await db.query(
      'task_tags',
      where: 'task_id = ? AND tag_id = ?',
      whereArgs: [taskId, tagId],
    );

    if (existing.isEmpty) {
      final tt = TaskTagModel(
        id: _uuid.v4(),
        taskId: taskId,
        tagId: tagId,
        syncStatus: 'pending',
        updatedAt: now,
      );
      await db.insert('task_tags', tt.toMap());
    } else {
      // 如果已存在且是已删除状态，则恢复
      if (existing.first['is_deleted'] == 1) {
        await db.update(
          'task_tags',
          {
            'is_deleted': 0,
            'sync_status': 'pending',
            'updated_at': now.millisecondsSinceEpoch,
          },
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
      }
    }
  }

  // 移除任务与标签的关联
  Future<void> unlinkTagFromTask(String taskId, String tagId) async {
    final db = await _dbHelper.database;
    await db.update(
      'task_tags',
      {
        'is_deleted': 1,
        'sync_status': 'pending',
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'task_id = ? AND tag_id = ?',
      whereArgs: [taskId, tagId],
    );
  }
}
