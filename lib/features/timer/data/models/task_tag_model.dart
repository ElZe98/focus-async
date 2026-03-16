class TaskTagModel {
  final String id;
  final String taskId;
  final String tagId;
  final String syncStatus;
  final bool isDeleted;
  final DateTime updatedAt;

  TaskTagModel({
    required this.id,
    required this.taskId,
    required this.tagId,
    this.syncStatus = 'pending',
    this.isDeleted = false,
    required this.updatedAt,
  });

  TaskTagModel copyWith({
    String? id,
    String? taskId,
    String? tagId,
    String? syncStatus,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return TaskTagModel(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      tagId: tagId ?? this.tagId,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'task_id': taskId,
      'tag_id': tagId,
      'sync_status': syncStatus,
      'is_deleted': isDeleted ? 1 : 0,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory TaskTagModel.fromMap(Map<String, dynamic> map) {
    return TaskTagModel(
      id: map['id'],
      taskId: map['task_id'],
      tagId: map['tag_id'],
      syncStatus: map['sync_status'] ?? 'pending',
      isDeleted: (map['is_deleted'] ?? 0) == 1,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }
}
