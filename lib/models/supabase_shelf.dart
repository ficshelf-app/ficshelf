import 'package:ficshelf/database/database.dart';

class SupabaseShelf {
  final String id;
  final String userId;
  final String name;
  final String? color;
  final String? description;
  final String? icon;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime modifiedAt;
  final bool isDeleted;

  SupabaseShelf({
    required this.id,
    required this.userId,
    required this.name,
    this.color,
    this.description,
    this.icon,
    this.createdAt,
    this.updatedAt,
    required this.modifiedAt,
    required this.isDeleted,
  });

  factory SupabaseShelf.fromJson(Map<String, dynamic> json) {
    return SupabaseShelf(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      name: json['name'] as String,
      color: json['color'] as String?,
      description: json['description'] as String?,
      icon: json['icon'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      modifiedAt: .parse(json['modified_at'] as String),
      isDeleted: json['is_deleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'color': color,
      'description': description,
      'icon': icon,
      'created_at': createdAt?.toUtc().toIso8601String(),
      'updated_at': updatedAt?.toUtc().toIso8601String(),
      'modified_at': modifiedAt.toUtc().toIso8601String(),
      'is_deleted': isDeleted,
    };
  }

  static SupabaseShelf fromShelf(Shelf shelf, String userId) {
    return SupabaseShelf(
      id: shelf.id,
      userId: userId,
      name: shelf.name,
      color: shelf.color,
      description: shelf.description,
      icon: shelf.icon,
      createdAt: shelf.createdAt,
      updatedAt: shelf.updatedAt,
      modifiedAt: shelf.modifiedAt,
      isDeleted: shelf.isDeleted,
    );
  }

  Shelf toShelf() {
    return Shelf(
      id: id,
      name: name,
      color: color,
      description: description,
      icon: icon,
      createdAt: createdAt ?? modifiedAt,
      updatedAt: updatedAt,
      modifiedAt: modifiedAt,
      isDeleted: isDeleted,
    );
  }
}
