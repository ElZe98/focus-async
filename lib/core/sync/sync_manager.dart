import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/api_client.dart';
import '../database/database_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../../features/timer/providers/task_provider.dart';
import '../../features/timer/providers/timer_provider.dart';
import '../../features/timer/providers/habit_provider.dart';
import '../../features/stats/providers/stats_provider.dart';
import '../../features/heatmap/providers/heatmap_provider.dart';
import 'sync_status_provider.dart';

final syncProvider = Provider((ref) => SyncManager(ref));

class SyncManager {
  final Ref _ref;
  final ApiClient _apiClient = ApiClient();
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  bool _isSyncing = false;
  DateTime? _lastSyncAttemptMemory; // 内存中记录上次同步尝试的时间

  SyncManager(this._ref);

  // 核心同步逻辑：先 Pull 后 Push
  Future<void> sync({bool force = false}) async {
    if (_isSyncing) return;
    
    final now = DateTime.now();
    if (!force && _lastSyncAttemptMemory != null) {
      final difference = now.difference(_lastSyncAttemptMemory!);
      if (difference.inMinutes < 5) {
        return;
      }
    }
    
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    if (token == null) return;

    try {
      _isSyncing = true;
      _ref.read(syncStatusProvider.notifier).updateSyncStatus(isSyncing: true);
      String? lastSyncAt = prefs.getString('last_sync_at');
      final db = await _dbHelper.database;
      
      // 核心修复：时钟偏移补偿
      // 如果是手动同步（下拉刷新），我们往回多拉一段时间（比如24小时）以确保补齐任何因设备时钟偏差导致的漏审数据
      String? pullTimestamp = lastSyncAt;
      if (force && lastSyncAt != null) {
        try {
          final lastDate = DateTime.parse(lastSyncAt);
          // 为了防止本地被服务器剥夺的“Z”导致错位，转换为 UTC 字符串进行匹配拉取
          pullTimestamp = lastDate.subtract(const Duration(hours: 24)).toUtc().toIso8601String();
        } catch (_) {
          pullTimestamp = null;
        }
      }

      debugPrint('🔄 开始同步... 拉取起点: ${pullTimestamp ?? "创始时间"} [强制同步: $force]');

    // 1. Pull: 从云端获取更新 (LWW 安全合并)
    final pullData = await _apiClient.pull(pullTimestamp);
    final List<dynamic> remoteRecords = pullData['records'];
    final List<dynamic> remoteTasks = pullData['tasks'];
    final List<dynamic> remoteTags = pullData['tags'] ?? [];
    final List<dynamic> remoteTaskTags = pullData['taskTags'] ?? [];
    final List<dynamic> remoteHabits = pullData['habits'] ?? [];
    final List<dynamic> remoteHabitLogs = pullData['habitLogs'] ?? [];
    final String serverTime = pullData['serverTime'];

    if (remoteTasks.isNotEmpty || remoteTags.isNotEmpty) {
      debugPrint('📥 收到远程数据: 任务 ${remoteTasks.length} 条, 标签 ${remoteTags.length} 条, 关系 ${remoteTaskTags.length} 条');
    }

    await db.transaction((txn) async {
      // 合并远程任务 (LWW: 仅在本地非 pending 且远程更近时覆盖)
      for (var task in remoteTasks) {
        final localTask = await txn.query('tasks', where: 'id = ?', whereArgs: [task['id']]);
        final remoteUpdatedAt = DateTime.parse(task['updatedAt']).millisecondsSinceEpoch;
        
        bool shouldUpdate = false;
        if (localTask.isEmpty) {
          shouldUpdate = true;
        } else {
          final localSyncStatus = localTask.first['sync_status'];
          final localUpdatedAt = localTask.first['updated_at'] as int;
          
          // 如果远程比本地新，并且本地不是待同步状态，则覆盖
          // 或者就算本地是待同步，但远程实在是非常新（极端冲突），也覆盖
          if (remoteUpdatedAt > localUpdatedAt && localSyncStatus != 'pending') {
            shouldUpdate = true;
          } else if (localSyncStatus == 'pending') {
            debugPrint('⚠️ 跳过远程任务: ${task['title']} (本地有未推送的修改)');
          } else if (remoteUpdatedAt <= localUpdatedAt) {
            // 这是正常情况，特别是我们有了 24 小时 drift 之后，会频繁拉到旧数据
          }
        }

        if (shouldUpdate) {
          debugPrint('📝 更新/写入本地任务: ${task['title']} (ID: ${task['id']})');
          await txn.insert(
            'tasks',
            {
              'id': task['id'],
              'title': task['title'],
              'status': task['status'],
              'priority': task['priority'],
              'notes': task['notes'], // 新增：同步备注
              'sync_status': 'synced',
              'is_deleted': task['isDeleted'] ? 1 : 0,
              'created_at': DateTime.parse(task['createdAt']).millisecondsSinceEpoch,
              'updated_at': remoteUpdatedAt,
              'start_time': task['startTime'] != null ? DateTime.parse(task['startTime']).millisecondsSinceEpoch : null,
              'deadline': task['deadline'] != null ? DateTime.parse(task['deadline']).millisecondsSinceEpoch : null,
            },

            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      // 合并远程记录
      for (var record in remoteRecords) {
        final localRecord = await txn.query('focus_records', where: 'id = ?', whereArgs: [record['id']]);
        final remoteUpdatedAt = DateTime.parse(record['updatedAt']).millisecondsSinceEpoch;

        bool shouldUpdate = false;
        if (localRecord.isEmpty) {
          shouldUpdate = true;
        } else {
          final localSyncStatus = localRecord.first['sync_status'];
          final localUpdatedAt = localRecord.first['updated_at'] as int;

          if (remoteUpdatedAt > localUpdatedAt && localSyncStatus != 'pending') {
            shouldUpdate = true;
          }
        }

        if (shouldUpdate) {
          await txn.insert(
            'focus_records',
            {
              'id': record['id'],
              'task_id': record['taskId'],
              'habit_id': record['habitId'],
              'device_id': record['deviceId'],
              'platform': record['platform'],
              'start_time': DateTime.parse(record['startTime']).millisecondsSinceEpoch,
              'end_time': record['endTime'] != null 
                  ? DateTime.parse(record['endTime']).millisecondsSinceEpoch 
                  : null,
              'duration_planned': record['durationPlanned'],
              'duration_actual': record['durationActual'],
              'status': record['status'],
              'sync_status': 'synced',
              'is_deleted': record['isDeleted'] ? 1 : 0,
              'created_at': DateTime.parse(record['createdAt']).millisecondsSinceEpoch,
              'updated_at': remoteUpdatedAt,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      // 合并远程标签 (Tags)
      for (var tag in remoteTags) {
        final localTag = await txn.query('tags', where: 'id = ?', whereArgs: [tag['id']]);
        final remoteUpdatedAt = DateTime.parse(tag['updatedAt']).millisecondsSinceEpoch;
        
        bool shouldUpdate = false;
        if (localTag.isEmpty) {
          shouldUpdate = true;
        } else {
          final localSyncStatus = localTag.first['sync_status'];
          final localUpdatedAt = localTag.first['updated_at'] as int;
          if (remoteUpdatedAt > localUpdatedAt && localSyncStatus != 'pending') {
            shouldUpdate = true;
          }
        }

        if (shouldUpdate) {
          await txn.insert('tags', {
            'id': tag['id'],
            'name': tag['name'],
            'color': tag['color'],
            'sync_status': 'synced',
            'is_deleted': tag['isDeleted'] ? 1 : 0,
            'created_at': DateTime.parse(tag['createdAt']).millisecondsSinceEpoch,
            'updated_at': remoteUpdatedAt,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      // 合并远程任务标签关系 (TaskTags)
      for (var tt in remoteTaskTags) {
        final localTT = await txn.query('task_tags', where: 'id = ?', whereArgs: [tt['id']]);
        final remoteUpdatedAt = DateTime.parse(tt['updatedAt']).millisecondsSinceEpoch;

        bool shouldUpdate = false;
        if (localTT.isEmpty) {
          shouldUpdate = true;
        } else {
          final localSyncStatus = localTT.first['sync_status'];
          final localUpdatedAt = localTT.first['updated_at'] as int;
          if (remoteUpdatedAt > localUpdatedAt && localSyncStatus != 'pending') {
            shouldUpdate = true;
          }
        }

        if (shouldUpdate) {
          await txn.insert('task_tags', {
            'id': tt['id'],
            'task_id': tt['taskId'],
            'tag_id': tt['tagId'],
            'sync_status': 'synced',
            'is_deleted': tt['isDeleted'] ? 1 : 0,
            'updated_at': remoteUpdatedAt,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      // 合并远程习惯 (Habits)
      for (var habit in remoteHabits) {
        final localHabit = await txn.query('habits', where: 'id = ?', whereArgs: [habit['id']]);
        final remoteUpdatedAt = DateTime.parse(habit['updatedAt']).millisecondsSinceEpoch;
        
        bool shouldUpdate = false;
        if (localHabit.isEmpty) {
          shouldUpdate = true;
        } else {
          final localSyncStatus = localHabit.first['sync_status'];
          final localUpdatedAt = localHabit.first['updated_at'] as int;
          if (remoteUpdatedAt > localUpdatedAt && localSyncStatus != 'pending') {
            shouldUpdate = true;
          }
        }

        if (shouldUpdate) {
          await txn.insert('habits', {
            'id': habit['id'],
            'name': habit['name'],
            'color': habit['color'],
            'icon': habit['icon'],
            'default_duration': habit['defaultDuration'],
            'goal_count_per_day': habit['goalCountPerDay'],
            'frequency_type': habit['frequencyType'],
            'frequency_value': habit['frequencyValue'],
            'auto_hide_on_done': habit['autoHideOnDone'] ? 1 : 0,
            'sync_status': 'synced',
            'is_deleted': habit['isDeleted'] ? 1 : 0,
            'created_at': DateTime.parse(habit['createdAt']).millisecondsSinceEpoch,
            'updated_at': remoteUpdatedAt,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      // 合并远程习惯记录 (HabitLogs)
      for (var log in remoteHabitLogs) {
        final localLog = await txn.query('habit_logs', where: 'id = ?', whereArgs: [log['id']]);
        final remoteUpdatedAt = DateTime.parse(log['updatedAt']).millisecondsSinceEpoch;

        bool shouldUpdate = false;
        if (localLog.isEmpty) {
          shouldUpdate = true;
        } else {
          final localSyncStatus = localLog.first['sync_status'];
          final localUpdatedAt = localLog.first['updated_at'] as int;

          if (remoteUpdatedAt > localUpdatedAt && localSyncStatus != 'pending') {
            shouldUpdate = true;
          }
        }

        if (shouldUpdate) {
          await txn.insert('habit_logs', {
            'id': log['id'],
            'habit_id': log['habitId'],
            'completed_at': DateTime.parse(log['completedAt']).millisecondsSinceEpoch,
            'value': log['value'],
            'associated_record_id': log['associatedRecordId'],
            'sync_status': 'synced',
            'is_deleted': log['isDeleted'] ? 1 : 0,
            'updated_at': remoteUpdatedAt,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });

    final localTasks = await db.query('tasks', where: "sync_status = 'pending'");
    final localRecords = await db.query('focus_records', where: "sync_status = 'pending'");
    final localTags = await db.query('tags', where: "sync_status = 'pending'");
    final localTaskTags = await db.query('task_tags', where: "sync_status = 'pending'");
    final localHabits = await db.query('habits', where: "sync_status = 'pending'");
    final localHabitLogs = await db.query('habit_logs', where: "sync_status = 'pending'");

    debugPrint('📤 待推送: 任务 ${localTasks.length}, 记录 ${localRecords.length}, 习惯 ${localHabits.length}, 记录 ${localHabitLogs.length}');

    if (localTasks.isNotEmpty || localRecords.isNotEmpty || localTags.isNotEmpty || localTaskTags.isNotEmpty || localHabits.isNotEmpty || localHabitLogs.isNotEmpty) {
      final pushTasks = localTasks.map((t) => {
        'id': t['id'],
        'title': t['title'],
        'status': t['status'],
        'priority': t['priority'],
        'notes': t['notes'], // 新增：推送备注
        'isDeleted': t['is_deleted'] == 1,
        'updatedAt': DateTime.fromMillisecondsSinceEpoch(t['updated_at'] as int, isUtc: true).toIso8601String(),
        'startTime': t['start_time'] != null ? DateTime.fromMillisecondsSinceEpoch(t['start_time'] as int, isUtc: true).toIso8601String() : null,
        'deadline': t['deadline'] != null ? DateTime.fromMillisecondsSinceEpoch(t['deadline'] as int, isUtc: true).toIso8601String() : null,
      }).toList();


      final pushRecords = localRecords.map((r) => {
        'id': r['id'],
        'taskId': r['task_id'],
        'habitId': r['habit_id'], // 新增：推送关联习惯
        'deviceId': r['device_id'],
        'platform': r['platform'],
        'startTime': DateTime.fromMillisecondsSinceEpoch(r['start_time'] as int, isUtc: true).toIso8601String(),
        'endTime': r['end_time'] != null ? DateTime.fromMillisecondsSinceEpoch(r['end_time'] as int, isUtc: true).toIso8601String() : null,
        'durationPlanned': r['duration_planned'],
        'durationActual': r['duration_actual'],
        'status': r['status'],
        'isDeleted': r['is_deleted'] == 1,
        'updatedAt': DateTime.fromMillisecondsSinceEpoch(r['updated_at'] as int, isUtc: true).toIso8601String(),
      }).toList();

      final pushTags = localTags.map((t) => {
        'id': t['id'],
        'name': t['name'],
        'color': t['color'],
        'isDeleted': t['is_deleted'] == 1,
        'updatedAt': DateTime.fromMillisecondsSinceEpoch(t['updated_at'] as int, isUtc: true).toIso8601String(),
      }).toList();

      final pushTaskTags = localTaskTags.map((tt) => {
        'id': tt['id'],
        'taskId': tt['task_id'],
        'tagId': tt['tag_id'],
        'isDeleted': tt['is_deleted'] == 1,
        'updatedAt': DateTime.fromMillisecondsSinceEpoch(tt['updated_at'] as int, isUtc: true).toIso8601String(),
      }).toList();

      final pushHabits = localHabits.map((h) => {
        'id': h['id'],
        'name': h['name'],
        'color': h['color'],
        'icon': h['icon'],
        'defaultDuration': h['default_duration'],
        'goalCountPerDay': h['goal_count_per_day'],
        'frequencyType': h['frequency_type'],
        'frequencyValue': h['frequency_value'],
        'autoHideOnDone': h['auto_hide_on_done'] == 1,
        'isDeleted': h['is_deleted'] == 1,
        'updatedAt': DateTime.fromMillisecondsSinceEpoch(h['updated_at'] as int, isUtc: true).toIso8601String(),
        'createdAt': DateTime.fromMillisecondsSinceEpoch(h['created_at'] as int, isUtc: true).toIso8601String(),
      }).toList();

      final pushHabitLogs = localHabitLogs.map((hl) => {
        'id': hl['id'],
        'habitId': hl['habit_id'],
        'completedAt': DateTime.fromMillisecondsSinceEpoch(hl['completed_at'] as int, isUtc: true).toIso8601String(),
        'value': hl['value'],
        'associatedRecordId': hl['associated_record_id'],
        'isDeleted': hl['is_deleted'] == 1,
        'updatedAt': DateTime.fromMillisecondsSinceEpoch(hl['updated_at'] as int, isUtc: true).toIso8601String(),
      }).toList();

      await _apiClient.push(pushRecords, pushTasks, tags: pushTags, taskTags: pushTaskTags, habits: pushHabits, habitLogs: pushHabitLogs);

      // 标记本地为已同步
      await db.update('focus_records', {'sync_status': 'synced'}, where: "sync_status = 'pending'");
      await db.update('tasks', {'sync_status': 'synced'}, where: "sync_status = 'pending'");
      await db.update('tags', {'sync_status': 'synced'}, where: "sync_status = 'pending'");
      await db.update('task_tags', {'sync_status': 'synced'}, where: "sync_status = 'pending'");
      await db.update('habits', {'sync_status': 'synced'}, where: "sync_status = 'pending'");
      await db.update('habit_logs', {'sync_status': 'synced'}, where: "sync_status = 'pending'");
    }

    // 3. 更新同步时间锚点
    await prefs.setString('last_sync_at', serverTime);
    _lastSyncAttemptMemory = DateTime.now();
    _ref.read(syncStatusProvider.notifier).updateSyncStatus(
      isSyncing: false,
      lastSyncAt: serverTime,
      isLoggedIn: true,
    );

    // 4. 重刷所有列表以同步 UI
    debugPrint('✅ 同步完成, 重置 UI 状态... 服务器时间: $serverTime');
    _invalidateRelevantProviders();

    } catch (e) {
      debugPrint('❌ 同步过程中发生错误: $e');
    } finally {
      _isSyncing = false;
      _ref.read(syncStatusProvider.notifier).updateSyncStatus(isSyncing: false);
    }
  }

  void _invalidateRelevantProviders() {
    // 强制触发 UI 列表和热力图的刷新
    // 延迟一小会儿执行，确保数据库写入彻底完成
    Future.microtask(() {
      _ref.invalidate(taskListProvider);
      _ref.invalidate(todayStatsProvider);
      _ref.invalidate(todayRecordsProvider);
      _ref.invalidate(heatmapDataProvider);
      _ref.invalidate(statsDataProvider);
      _ref.invalidate(habitListProvider);
      _ref.invalidate(todayHabitLogsProvider);
      _ref.invalidate(visibleHabitsProvider);
      _ref.invalidate(habitCycleProgressProvider);
    });
  }
}
