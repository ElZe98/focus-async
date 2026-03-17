import 'package:uuid/uuid.dart';

class HabitModel {
  final String id;
  final String name;
  final String color;
  final String? icon;
  final int? defaultDuration; // seconds
  final int goalCountPerDay;
  final String frequencyType; // 'daily', 'weekly', 'monthly'
  final int frequencyValue;
  final bool autoHideOnDone;
  final bool isDeleted;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  HabitModel({
    String? id,
    required this.name,
    this.color = '#E67E22',
    this.icon,
    this.defaultDuration,
    this.goalCountPerDay = 1,
    this.frequencyType = 'daily',
    this.frequencyValue = 1,
    this.autoHideOnDone = false,
    this.isDeleted = false,
    this.syncStatus = 'pending',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color': color,
      'icon': icon,
      'default_duration': defaultDuration,
      'goal_count_per_day': goalCountPerDay,
      'frequency_type': frequencyType,
      'frequency_value': frequencyValue,
      'auto_hide_on_done': autoHideOnDone ? 1 : 0,
      'is_deleted': isDeleted ? 1 : 0,
      'sync_status': syncStatus,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory HabitModel.fromMap(Map<String, dynamic> map) {
    return HabitModel(
      id: map['id'] as String?,
      name: map['name'] as String,
      color: map['color']?.toString() ?? '#E67E22',
      icon: map['icon']?.toString(),
      defaultDuration: _toInt(map['default_duration']),
      goalCountPerDay: _toInt(map['goal_count_per_day']) ?? 1,
      frequencyType: map['frequency_type']?.toString() ?? 'daily',
      frequencyValue: _toInt(map['frequency_value']) ?? 1,
      autoHideOnDone: _toInt(map['auto_hide_on_done']) == 1,
      isDeleted: _toInt(map['is_deleted']) == 1,
      syncStatus: map['sync_status']?.toString() ?? 'pending',
      createdAt: _toDateTime(map['created_at']),
      updatedAt: _toDateTime(map['updated_at']),
    );
  }

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    return null;
  }

  static DateTime _toDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
      final intValue = int.tryParse(value);
      if (intValue != null) return DateTime.fromMillisecondsSinceEpoch(intValue);
    }
    return DateTime.now();
  }

  HabitModel copyWith({
    String? name,
    String? color,
    String? icon,
    int? defaultDuration,
    int? goalCountPerDay,
    String? frequencyType,
    int? frequencyValue,
    bool? autoHideOnDone,
    bool? isDeleted,
    String? syncStatus,
  }) {
    return HabitModel(
      id: id,
      name: name ?? this.name,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      defaultDuration: defaultDuration ?? this.defaultDuration,
      goalCountPerDay: goalCountPerDay ?? this.goalCountPerDay,
      frequencyType: frequencyType ?? this.frequencyType,
      frequencyValue: frequencyValue ?? this.frequencyValue,
      autoHideOnDone: autoHideOnDone ?? this.autoHideOnDone,
      isDeleted: isDeleted ?? this.isDeleted,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
