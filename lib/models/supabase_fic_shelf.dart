class SupabaseFicShelf {
  final String ficId;
  final String shelfId;
  final String userId;
  final DateTime modifiedAt;

  SupabaseFicShelf({
    required this.ficId,
    required this.shelfId,
    required this.userId,
    required this.modifiedAt,
  });

  factory SupabaseFicShelf.fromJson(Map<String, dynamic> json) {
    return SupabaseFicShelf(
      ficId: json['fic_id'] as String,
      shelfId: json['shelf_id'] as String,
      userId: json['user_id'] as String,
      modifiedAt: .parse(json['modified_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fic_id': ficId,
      'shelf_id': shelfId,
      'user_id': userId,
      'modified_at': modifiedAt.toIso8601String(),
    };
  }
}
