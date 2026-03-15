import 'package:ficshelf/database/database.dart';

class SupabaseFicShelf {
  final String ficId;
  final String shelfId;
  final String userId;
  final DateTime modifiedAt;
  final bool isDeleted;

  SupabaseFicShelf({
    required this.ficId,
    required this.shelfId,
    required this.userId,
    required this.modifiedAt,
    required this.isDeleted,
  });

  factory SupabaseFicShelf.fromJson(Map<String, dynamic> json) {
    return SupabaseFicShelf(
      ficId: json['fic_id'] as String,
      shelfId: json['shelf_id'] as String,
      userId: json['user_id'] as String,
      modifiedAt: .parse(json['modified_at'] as String),
      isDeleted: json['is_deleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fic_id': ficId,
      'shelf_id': shelfId,
      'user_id': userId,
      'modified_at': modifiedAt.toUtc().toIso8601String(),
      'is_deleted': isDeleted,
    };
  }

  static SupabaseFicShelf fromFicShelf(FicShelf ficShelf, String userId) {
    return SupabaseFicShelf(
      ficId: ficShelf.ficId,
      shelfId: ficShelf.shelfId,
      userId: userId,
      modifiedAt: ficShelf.modifiedAt,
      isDeleted: ficShelf.isDeleted,
    );
  }

  FicShelf toFicShelf() {
    return FicShelf(
      ficId: ficId,
      shelfId: shelfId,
      modifiedAt: modifiedAt,
      isDeleted: isDeleted,
    );
  }
}
