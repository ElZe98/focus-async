import 'package:path/path.dart';
import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('focus_sync.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    if (Platform.isWindows || Platform.isLinux) {
      // Use ffi for windows and linux
      sqfliteFfiInit();
      var databaseFactory = databaseFactoryFfi;
      
      // 使用应用程序支持目录，确保路径在所有环境下一致且可写
      final appSupportDir = await getApplicationSupportDirectory();
      final dbPath = join(appSupportDir.path, 'focus_sync.db');
      
      final db = await databaseFactory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 11,
          onCreate: _createDB,
          onUpgrade: _onUpgrade,
        ),

      );
      
      // 防御性编程：确保关键字段在所有环境下都存在（热修复）
      await _ensureColumnsExist(db);
      return db;
    } else {
      // Use default logic for Android/iOS/macOS
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, filePath);

      final db = await openDatabase(
        path,
        version: 11,
        onCreate: _createDB,
        onUpgrade: _onUpgrade,
      );

      
      await _ensureColumnsExist(db);
      return db;
    }
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const integerType = 'INTEGER NOT NULL';
    const intNullableType = 'INTEGER';

    // 专注记录表
    await db.execute('''
CREATE TABLE focus_records (
  id $idType,
  task_id TEXT,
  habit_id TEXT, -- 新增：关联习惯
  device_id $textType,
  platform $textType,
  start_time $integerType,
  end_time $intNullableType,
  duration_planned $integerType,
  duration_actual $intNullableType,
  status $textType,
  sync_status $textType DEFAULT 'pending',
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at $integerType,
  updated_at $integerType
)
''');

    // 任务管理表
    await db.execute('''
CREATE TABLE tasks (
  id $idType,
  title $textType,
  status $textType DEFAULT 'todo',
  priority $integerType DEFAULT 0,
  notes TEXT, -- 新增：任务备注
  start_time $intNullableType, -- 新增：开始时间
  deadline $intNullableType, -- 新增：截止时间
  sync_status $textType DEFAULT 'pending',
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at $integerType,
  updated_at $integerType
)

''');

    // 用户设置表
    await db.execute('''
CREATE TABLE user_settings (
  id $idType,
  focus_duration $integerType,
  short_break_duration $integerType,
  long_break_duration $integerType,
  long_break_interval $integerType,
  auto_start_break INTEGER NOT NULL DEFAULT 0,
  auto_start_next_focus INTEGER NOT NULL DEFAULT 0,
  heatmap_metric $textType DEFAULT 'count',
  theme_mode $textType DEFAULT 'dark',
  is_launch_at_startup INTEGER NOT NULL DEFAULT 0,
  updated_at $integerType
)
''');

    // 标签表
    await db.execute('''
CREATE TABLE tags (
  id $idType,
  name $textType,
  color $textType DEFAULT '#757575',
  sync_status $textType DEFAULT 'pending',
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at $integerType,
  updated_at $integerType
)
''');

    // 任务标签关联表 (多对多)
    await db.execute('''
CREATE TABLE task_tags (
  id $idType,
  task_id $textType,
  tag_id $textType,
  sync_status $textType DEFAULT 'pending',
  is_deleted INTEGER NOT NULL DEFAULT 0,
  updated_at $integerType,
  UNIQUE(task_id, tag_id)
)
''');

    // 习惯定义表
    await db.execute('''
CREATE TABLE habits (
  id $idType,
  name $textType,
  color $textType DEFAULT '#E67E22',
  icon TEXT,
  default_duration INTEGER,
  goal_count_per_day INTEGER DEFAULT 1,
  frequency_type TEXT DEFAULT 'daily',
  frequency_value INTEGER DEFAULT 1,
  auto_hide_on_done INTEGER NOT NULL DEFAULT 0,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  sync_status $textType DEFAULT 'pending',
  created_at $integerType,
  updated_at $integerType
)
''');

    // 习惯记录表
    await db.execute('''
CREATE TABLE habit_logs (
  id $idType,
  habit_id $textType,
  completed_at $integerType,
  value INTEGER DEFAULT 1,
  associated_record_id TEXT,
  sync_status $textType DEFAULT 'pending',
  is_deleted INTEGER NOT NULL DEFAULT 0,
  updated_at $integerType
)
''');
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // 专注记录表增加 task_id 和 is_deleted
      await db.execute('ALTER TABLE focus_records ADD COLUMN task_id TEXT');
      await db.execute('ALTER TABLE focus_records ADD COLUMN is_deleted INTEGER NOT NULL DEFAULT 0');
      
      // 创建新的任务管理表
      await db.execute('''
CREATE TABLE tasks (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  status TEXT DEFAULT 'todo',
  priority INTEGER DEFAULT 0,
  sync_status TEXT DEFAULT 'pending',
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER,
  updated_at INTEGER
)
''');
    }
    
    if (oldVersion < 5) {
      // 强制检查并创建标签相关表 (使用 IF NOT EXISTS 确保安全)
      await db.execute('''
CREATE TABLE IF NOT EXISTS tags (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  color TEXT DEFAULT '#757575',
  sync_status TEXT DEFAULT 'pending',
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER,
  updated_at INTEGER
)
''');

      await db.execute('''
CREATE TABLE IF NOT EXISTS task_tags (
  id TEXT PRIMARY KEY,
  task_id TEXT NOT NULL,
  tag_id TEXT NOT NULL,
  sync_status TEXT DEFAULT 'pending',
  is_deleted INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER,
  UNIQUE(task_id, tag_id)
)
''');
    }

    if (oldVersion < 6) {
      // 增加开机自启字段
      await db.execute('ALTER TABLE user_settings ADD COLUMN is_launch_at_startup INTEGER NOT NULL DEFAULT 0');
    }

    if (oldVersion < 7) {
      // 习惯定义表
      await db.execute('''
CREATE TABLE IF NOT EXISTS habits (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  color TEXT DEFAULT '#E67E22',
  icon TEXT,
  default_duration INTEGER,
  goal_count_per_day INTEGER DEFAULT 1,
  frequency_type TEXT DEFAULT 'daily',
  frequency_value INTEGER DEFAULT 1,
  auto_hide_on_done INTEGER NOT NULL DEFAULT 0,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  sync_status TEXT DEFAULT 'pending',
  created_at INTEGER,
  updated_at INTEGER
)
''');

      // 习惯记录表
      await db.execute('''
CREATE TABLE IF NOT EXISTS habit_logs (
  id TEXT PRIMARY KEY,
  habit_id TEXT NOT NULL,
  completed_at INTEGER NOT NULL,
  value INTEGER DEFAULT 1,
  associated_record_id TEXT,
  sync_status TEXT DEFAULT 'pending',
  is_deleted INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER
)
''');
    }

    if (oldVersion < 8) {
      // Version 8: 强制检查并修复习惯系统表缺失问题 (针对 Mac 端迁移失败的补救)
      await db.execute('''
CREATE TABLE IF NOT EXISTS habits (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  color TEXT DEFAULT '#E67E22',
  icon TEXT,
  default_duration INTEGER,
  goal_count_per_day INTEGER DEFAULT 1,
  frequency_type TEXT DEFAULT 'daily',
  frequency_value INTEGER DEFAULT 1,
  auto_hide_on_done INTEGER NOT NULL DEFAULT 0,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  sync_status TEXT DEFAULT 'pending',
  created_at INTEGER,
  updated_at INTEGER
)
''');

      await db.execute('''
CREATE TABLE IF NOT EXISTS habit_logs (
  id TEXT PRIMARY KEY,
  habit_id TEXT NOT NULL,
  completed_at INTEGER NOT NULL,
  value INTEGER DEFAULT 1,
  associated_record_id TEXT,
  sync_status TEXT DEFAULT 'pending',
  is_deleted INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER
)
''');
    }

      if (oldVersion < 9) {
        // Version 9: 专注记录表增加 habit_id 关联
        try {
          await db.execute('ALTER TABLE focus_records ADD COLUMN habit_id TEXT');
          debugPrint('FocusSync: Database upgraded to V9 (habit_id added)');
        } catch (e) {
          debugPrint('FocusSync: V9 migration warning (might already exist): $e');
        }
      }
      
      if (oldVersion < 10) {
        // Version 10: 任务表增加备注功能
        try {
          await db.execute('ALTER TABLE tasks ADD COLUMN notes TEXT');
          debugPrint('FocusSync: Database upgraded to V10 (notes added to tasks)');
        } catch (e) {
          debugPrint('FocusSync: V10 migration warning: $e');
        }
      }

      if (oldVersion < 11) {
        // Version 11: 任务表增加开始时间和截止时间
        try {
          await db.execute('ALTER TABLE tasks ADD COLUMN start_time INTEGER');
          await db.execute('ALTER TABLE tasks ADD COLUMN deadline INTEGER');
          debugPrint('FocusSync: Database upgraded to V11 (start_time and deadline added to tasks)');
        } catch (e) {
          debugPrint('FocusSync: V11 migration warning: $e');
        }
      }

  }

  // 防御性字段审计：自动补全缺失逻辑列，根治特定平台同步/迁移失败导致的崩溃
  Future<void> _ensureColumnsExist(Database db) async {
    try {
      // 检查 focus_records 是否有 habit_id
      final List<Map<String, dynamic>> columns = await db.rawQuery('PRAGMA table_info(focus_records)');
      final bool hasHabitId = columns.any((c) => c['name'] == 'habit_id');
      if (!hasHabitId) {
        await db.execute('ALTER TABLE focus_records ADD COLUMN habit_id TEXT');
        debugPrint('FocusSync: Self-healed focus_records (added habit_id)');
      }

      // 检查 tasks 是否有 notes
      final List<Map<String, dynamic>> taskColumns = await db.rawQuery('PRAGMA table_info(tasks)');
      final bool hasNotes = taskColumns.any((c) => c['name'] == 'notes');
      if (!hasNotes) {
        await db.execute('ALTER TABLE tasks ADD COLUMN notes TEXT');
        debugPrint('FocusSync: Self-healed tasks (added notes)');
      }

      // 检查 tasks 是否有 start_time/deadline
      final bool hasStartTime = taskColumns.any((c) => c['name'] == 'start_time');
      if (!hasStartTime) {
        await db.execute('ALTER TABLE tasks ADD COLUMN start_time INTEGER');
        debugPrint('FocusSync: Self-healed tasks (added start_time)');
      }
      final bool hasDeadline = taskColumns.any((c) => c['name'] == 'deadline');
      if (!hasDeadline) {
        await db.execute('ALTER TABLE tasks ADD COLUMN deadline INTEGER');
        debugPrint('FocusSync: Self-healed tasks (added deadline)');
      }

    } catch (e) {
      debugPrint('FocusSync: Self-healing error: $e');
    }
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
