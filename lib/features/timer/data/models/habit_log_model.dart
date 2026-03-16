class HabitLogModel {
  final String id;
  final String habitId;
  final DateTime completedAt;
  final int value;
  final String? associatedRecordId;
  final String syncStatus;
  final bool isDeleted;
  final DateTime updatedAt;

  HabitLogModel({
    required this.id,
    required this.habitId,
    required this.completedAt,
    this.value = 1,
    this.associatedRecordId,
    this.syncStatus = 'pending',
    this.isDeleted = false,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'habit_id': habitId,
      'completed_at': completedAt.millisecondsSinceEpoch,
      'value': value,
      'associated_record_id': associatedRecordId,
      'sync_status': syncStatus,
      'is_deleted': isDeleted ? 1 : 0,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory HabitLogModel.fromMap(Map<String, dynamic> map) {
    return HabitLogModel(
      id: map['id'],
      habitId: map['habit_id'],
      completedAt: DateTime.fromMillisecondsSinceEpoch(map['completed_at']),
      value: map['value'] ?? 1,
      associatedRecordId: map['associated_record_id'],
      syncStatus: map['sync_status'] ?? 'pending',
      isDeleted: (map['is_deleted'] ?? 0) == 1,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']),
    );
  }
}
