import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/user_settings.dart';
import '../data/repositories/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository();
});

class SettingsNotifier extends AsyncNotifier<UserSettings> {
  late final SettingsRepository _repository;

  @override
  Future<UserSettings> build() async {
    _repository = ref.read(settingsRepositoryProvider);
    return await _repository.getSettings();
  }

  Future<void> updateSetting({
    int? focusDuration,
    int? shortBreakDuration,
    int? longBreakDuration,
    bool? autoStartBreak,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final current = await _repository.getSettings();
      final updated = current.copyWith(
        focusDuration: focusDuration,
        shortBreakDuration: shortBreakDuration,
        longBreakDuration: longBreakDuration,
        autoStartBreak: autoStartBreak,
      );
      await _repository.updateSettings(updated);
      return updated;
    });
  }
}

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, UserSettings>(() {
  return SettingsNotifier();
});
