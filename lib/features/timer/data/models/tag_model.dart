import 'dart:convert';

class TagModel {
  final String id;
  final String name;
  final String color;
  final String syncStatus;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  TagModel({
    required this.id,
    required this.name,
    this.color = '#757575',
    this.syncStatus = 'pending',
    this.isDeleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  TagModel copyWith({
    String? id,
    String? name,
    String? color,
    String? syncStatus,
    bool? isDeleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TagModel(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color': color,
      'sync_status': syncStatus,
      'is_deleted': isDeleted ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory TagModel.fromMap(Map<String, dynamic> map) {
    return TagModel(
      id: map['id'] as String,
      name: map['name'] as String,
      color: map['color']?.toString() ?? '#757575',
      syncStatus: map['sync_status']?.toString() ?? 'pending',
      isDeleted: _toInt(map['is_deleted']) == 1,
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

  String toJson() => json.encode(toMap());

  factory TagModel.fromJson(String source) => TagModel.fromMap(json.decode(source));
}
