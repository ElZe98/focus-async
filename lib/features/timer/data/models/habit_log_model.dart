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
      id: map['id'] as String,
      habitId: map['habit_id'] as String,
      completedAt: _toDateTime(map['completed_at']),
      value: _toInt(map['value']) ?? 1,
      associatedRecordId: map['associated_record_id'] as String?,
      syncStatus: map['sync_status']?.toString() ?? 'pending',
      isDeleted: _toInt(map['is_deleted']) == 1,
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
}
