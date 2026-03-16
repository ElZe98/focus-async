import '../../../../core/database/database_helper.dart';
import '../models/user_settings.dart';

class SettingsRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<UserSettings> getSettings() async {
    final db = await _dbHelper.database;
    final maps = await db.query('user_settings', limit: 1);

    if (maps.isNotEmpty) {
      return UserSettings.fromMap(maps.first);
    } else {
      // Create default settings if not exists
      final defaultSet = UserSettings.defaultSettings();
      await db.insert('user_settings', defaultSet.toMap());
      return defaultSet;
    }
  }

  Future<void> updateSettings(UserSettings settings) async {
    final db = await _dbHelper.database;
    final updated = settings.copyWith(updatedAt: DateTime.now());
    
    final count = await db.update(
      'user_settings',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [updated.id],
    );

    // Should not happen unless db corrupted, fallback
    if (count == 0) {
      await db.insert('user_settings', updated.toMap());
    }
  }
}
