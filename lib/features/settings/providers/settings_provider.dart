import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/user_settings.dart';
import '../data/repositories/settings_repository.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'dart:io';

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
    bool? isLaunchAtStartup,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final current = await _repository.getSettings();
      final updated = current.copyWith(
        focusDuration: focusDuration,
        shortBreakDuration: shortBreakDuration,
        longBreakDuration: longBreakDuration,
        autoStartBreak: autoStartBreak,
        isLaunchAtStartup: isLaunchAtStartup,
      );
      
      // Handle Windows/Desktop startup registration
      if (isLaunchAtStartup != null && (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
        if (isLaunchAtStartup) {
          await launchAtStartup.enable();
        } else {
          await launchAtStartup.disable();
        }
      }

      await _repository.updateSettings(updated);
      return updated;
    });
  }
}

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, UserSettings>(() {
  return SettingsNotifier();
});
