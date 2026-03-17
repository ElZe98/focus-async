class TaskModel {
  final String id;
  final String title;
  final String status;
  final int priority;
  final String? notes; // 新增：任务备注
  final String syncStatus; // pending, synced
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? startTime;
  final DateTime? deadline;


  const TaskModel({
    required this.id,
    required this.title,
    this.status = 'todo',
    this.priority = 0,
    this.notes,
    this.syncStatus = 'pending',
    this.isDeleted = false,
    required this.createdAt,
    required this.updatedAt,
    this.startTime,
    this.deadline,
  });


  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'status': status,
      'priority': priority,
      'notes': notes,
      'sync_status': syncStatus,
      'is_deleted': isDeleted ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
      'start_time': startTime?.millisecondsSinceEpoch,
      'deadline': deadline?.millisecondsSinceEpoch,
    };

  }

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      id: map['id'] as String,
      title: map['title'] as String,
      status: map['status'] as String? ?? 'todo',
      priority: _toInt(map['priority']) ?? 0,
      notes: map['notes']?.toString(), // 显式转换为 String?，防止一些底层驱动产生的类型偏差
      syncStatus: map['sync_status'] as String? ?? 'synced',
      isDeleted: _toInt(map['is_deleted']) == 1,
      createdAt: _toDateTime(map['created_at']),
      updatedAt: _toDateTime(map['updated_at']),
      startTime: map['start_time'] != null ? _toDateTime(map['start_time']) : null,
      deadline: map['deadline'] != null ? _toDateTime(map['deadline']) : null,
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

  TaskModel copyWith({
    String? id,
    String? title,
    String? status,
    int? priority,
    String? notes,
    String? syncStatus,
    bool? isDeleted,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? startTime,
    DateTime? deadline,
    bool clearStartTime = false,
    bool clearDeadline = false,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      notes: notes ?? this.notes,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      startTime: clearStartTime ? null : (startTime ?? this.startTime),
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
    );
  }
}
