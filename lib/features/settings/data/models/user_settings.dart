class UserSettings {
  final String id;
  final int focusDuration;
  final int shortBreakDuration;
  final int longBreakDuration;
  final int longBreakInterval;
  final bool autoStartBreak;
  final bool autoStartNextFocus;
  final String heatmapMetric;
  final String themeMode;
  final bool isLaunchAtStartup;
  final DateTime updatedAt;

  const UserSettings({
    required this.id,
    required this.focusDuration,
    required this.shortBreakDuration,
    required this.longBreakDuration,
    required this.longBreakInterval,
    required this.autoStartBreak,
    required this.autoStartNextFocus,
    required this.heatmapMetric,
    required this.themeMode,
    required this.isLaunchAtStartup,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'focus_duration': focusDuration,
      'short_break_duration': shortBreakDuration,
      'long_break_duration': longBreakDuration,
      'long_break_interval': longBreakInterval,
      'auto_start_break': autoStartBreak ? 1 : 0,
      'auto_start_next_focus': autoStartNextFocus ? 1 : 0,
      'heatmap_metric': heatmapMetric,
      'theme_mode': themeMode,
      'is_launch_at_startup': isLaunchAtStartup ? 1 : 0,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory UserSettings.fromMap(Map<String, dynamic> map) {
    return UserSettings(
      id: map['id'] as String,
      focusDuration: map['focus_duration'] as int,
      shortBreakDuration: map['short_break_duration'] as int,
      longBreakDuration: map['long_break_duration'] as int,
      longBreakInterval: map['long_break_interval'] as int,
      autoStartBreak: (map['auto_start_break'] as int) == 1,
      autoStartNextFocus: (map['auto_start_next_focus'] as int) == 1,
      heatmapMetric: map['heatmap_metric'] as String,
      themeMode: map['theme_mode'] as String,
      isLaunchAtStartup: (map['is_launch_at_startup'] ?? 0) == 1,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  factory UserSettings.defaultSettings() {
    return UserSettings(
      id: 'default_local',
      focusDuration: 25 * 60,
      shortBreakDuration: 5 * 60,
      longBreakDuration: 15 * 60,
      longBreakInterval: 4,
      autoStartBreak: false,
      autoStartNextFocus: false,
      heatmapMetric: 'count',
      themeMode: 'dark',
      isLaunchAtStartup: false,
      updatedAt: DateTime.now(),
    );
  }

  UserSettings copyWith({
    String? id,
    int? focusDuration,
    int? shortBreakDuration,
    int? longBreakDuration,
    int? longBreakInterval,
    bool? autoStartBreak,
    bool? autoStartNextFocus,
    String? heatmapMetric,
    String? themeMode,
    bool? isLaunchAtStartup,
    DateTime? updatedAt,
  }) {
    return UserSettings(
      id: id ?? this.id,
      focusDuration: focusDuration ?? this.focusDuration,
      shortBreakDuration: shortBreakDuration ?? this.shortBreakDuration,
      longBreakDuration: longBreakDuration ?? this.longBreakDuration,
      longBreakInterval: longBreakInterval ?? this.longBreakInterval,
      autoStartBreak: autoStartBreak ?? this.autoStartBreak,
      autoStartNextFocus: autoStartNextFocus ?? this.autoStartNextFocus,
      heatmapMetric: heatmapMetric ?? this.heatmapMetric,
      themeMode: themeMode ?? this.themeMode,
      isLaunchAtStartup: isLaunchAtStartup ?? this.isLaunchAtStartup,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
