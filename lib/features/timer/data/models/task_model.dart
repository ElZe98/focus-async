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
    };
  }

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      id: map['id'] as String,
      title: map['title'] as String,
      status: map['status'] as String? ?? 'todo',
      priority: map['priority'] as int? ?? 0,
      notes: map['notes']?.toString(), // 显式转换为 String?，防止一些底层驱动产生的类型偏差
      syncStatus: map['sync_status'] as String? ?? 'synced',
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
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
    );
  }
}
