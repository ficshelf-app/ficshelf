import 'package:ficshelf/database/database.dart';

class SupabaseShelf {
  final String id;
  final String userId;
  final String name;
  final String? color;
  final String? description;
  final String? emoji;
  final String? icon;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime modifiedAt;

  SupabaseShelf({
    required this.id,
    required this.userId,
    required this.name,
    this.color,
    this.description,
    this.emoji,
    this.icon,
    this.createdAt,
    this.updatedAt,
    required this.modifiedAt,
  });

  factory SupabaseShelf.fromJson(Map<String, dynamic> json) {
    return SupabaseShelf(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      name: json['name'] as String,
      color: json['color'] as String?,
      description: json['description'] as String?,
      emoji: json['emoji'] as String?,
      icon: json['icon'] as String?,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at'] as String) : null,
      modifiedAt: .parse(json['modified_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'color': color,
      'description': description,
      'emoji': emoji,
      'icon': icon,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'modified_at': modifiedAt.toIso8601String(),
    };
  }

  static SupabaseShelf fromShelf(Shelf shelf, String userId) {
    return SupabaseShelf(
      id: shelf.id,
      userId: userId,
      name: shelf.name,
      color: shelf.color,
      description: shelf.description,
      emoji: shelf.emoji,
      icon: shelf.icon,
      createdAt: shelf.createdAt,
      updatedAt: shelf.updatedAt,
      modifiedAt: shelf.modifiedAt,
    );
  }

  Shelf toShelf() {
    return Shelf(
      id: id,
      name: name,
      color: color,
      description: description,
      emoji: emoji,
      icon: icon,
      createdAt: createdAt ?? DateTime.now().toUtc(),
      updatedAt: updatedAt,
      modifiedAt: modifiedAt,
    );
  }
}
