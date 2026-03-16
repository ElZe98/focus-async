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
      id: map['id'],
      name: map['name'],
      color: map['color'] ?? '#E67E22',
      icon: map['icon'],
      defaultDuration: map['default_duration'],
      goalCountPerDay: map['goal_count_per_day'] ?? 1,
      frequencyType: map['frequency_type'] ?? 'daily',
      frequencyValue: map['frequency_value'] ?? 1,
      autoHideOnDone: (map['auto_hide_on_done'] ?? 0) == 1,
      isDeleted: (map['is_deleted'] ?? 0) == 1,
      syncStatus: map['sync_status'] ?? 'pending',
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']),
    );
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
