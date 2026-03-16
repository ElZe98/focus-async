class FocusRecord {
  final String id;
  final String? taskId; // 关联的任务ID
  final String? habitId; // 新增：关联的习惯ID
  final String deviceId;
  final String platform;
  final DateTime startTime;
  final DateTime? endTime;
  final int durationPlanned;
  final int? durationActual;
  final String status;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted; // 修改：从 deletedAt 改为 isDeleted

  const FocusRecord({
    required this.id,
    this.taskId,
    this.habitId,
    required this.deviceId,
    required this.platform,
    required this.startTime,
    this.endTime,
    required this.durationPlanned,
    this.durationActual,
    required this.status,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'task_id': taskId,
      'habit_id': habitId,
      'device_id': deviceId,
      'platform': platform,
      'start_time': startTime.millisecondsSinceEpoch,
      'end_time': endTime?.millisecondsSinceEpoch,
      'duration_planned': durationPlanned,
      'duration_actual': durationActual,
      'status': status,
      'sync_status': syncStatus,
      'is_deleted': isDeleted ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory FocusRecord.fromMap(Map<String, dynamic> map) {
    return FocusRecord(
      id: map['id'] as String,
      taskId: map['task_id'] as String?,
      habitId: map['habit_id'] as String?,
      deviceId: map['device_id'] as String,
      platform: map['platform'] as String,
      startTime: DateTime.fromMillisecondsSinceEpoch(map['start_time'] as int),
      endTime: map['end_time'] != null ? DateTime.fromMillisecondsSinceEpoch(map['end_time'] as int) : null,
      durationPlanned: map['duration_planned'] as int,
      durationActual: map['duration_actual'] as int?,
      status: map['status'] as String,
      syncStatus: map['sync_status'] as String,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  FocusRecord copyWith({
    String? id,
    String? taskId,
    String? habitId,
    String? deviceId,
    String? platform,
    DateTime? startTime,
    DateTime? endTime,
    int? durationPlanned,
    int? durationActual,
    String? status,
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return FocusRecord(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      habitId: habitId ?? this.habitId,
      deviceId: deviceId ?? this.deviceId,
      platform: platform ?? this.platform,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      durationPlanned: durationPlanned ?? this.durationPlanned,
      durationActual: durationActual ?? this.durationActual,
      status: status ?? this.status,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}
