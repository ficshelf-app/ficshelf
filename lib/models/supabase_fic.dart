import 'package:ficshelf/database/database.dart';

class SupabaseFic {
  final String id;
  final String userId;
  final String title;
  final String author;
  final int words;
  final String? source;
  final String? description;
  final int? chapters;
  final String status;
  final String readStatus;
  final int? readChapter;
  final int? rating;
  final String? review;
  final String tags;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime addedAt;
  final DateTime? finishedAt;
  final DateTime modifiedAt;
  final bool isDeleted;

  SupabaseFic({
    required this.id,
    required this.userId,
    required this.title,
    required this.author,
    required this.words,
    this.source,
    this.description,
    this.chapters,
    required this.status,
    required this.readStatus,
    this.readChapter,
    this.rating,
    this.review,
    required this.tags,
    this.createdAt,
    this.updatedAt,
    required this.addedAt,
    this.finishedAt,
    required this.modifiedAt,
    required this.isDeleted,
  });

  factory SupabaseFic.fromJson(Map<String, dynamic> json) {
    return SupabaseFic(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      author: json['author'] as String,
      words: json['words'] as int,
      source: json['source'] as String?,
      description: json['description'] as String?,
      chapters: json['chapters'] as int?,
      status: json['status'] as String,
      readStatus: json['read_status'] as String,
      readChapter: json['read_chapter'] as int?,
      rating: json['rating'] as int?,
      review: json['review'] as String?,
      tags: json['tags'] as String,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      addedAt: .parse(json['added_at'] as String),
      finishedAt: json['finished_at'] != null
          ? DateTime.parse(json['finished_at'] as String)
          : null,
      modifiedAt: .parse(json['modified_at'] as String),
      isDeleted: json['is_deleted'] as bool,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'author': author,
      'words': words,
      'source': source,
      'description': description,
      'chapters': chapters,
      'status': status,
      'read_status': readStatus,
      'read_chapter': readChapter,
      'rating': rating,
      'review': review,
      'tags': tags,
      'created_at': createdAt?.toUtc().toIso8601String(),
      'updated_at': updatedAt?.toUtc().toIso8601String(),
      'added_at': addedAt.toUtc().toIso8601String(),
      'finished_at': finishedAt?.toUtc().toIso8601String(),
      'modified_at': modifiedAt.toUtc().toIso8601String(),
      'is_deleted': isDeleted,
    };
  }

  static SupabaseFic fromFic(Fic fic, String userId) {
    return SupabaseFic(
      id: fic.id,
      userId: userId,
      title: fic.title,
      author: fic.author,
      words: fic.words,
      source: fic.source,
      description: fic.description,
      chapters: fic.chapters,
      status: fic.status.value,
      readStatus: fic.readStatus.value,
      readChapter: fic.readChapter,
      rating: fic.rating,
      review: fic.review,
      tags: fic.tags,
      createdAt: fic.createdAt,
      updatedAt: fic.updatedAt,
      addedAt: fic.addedAt,
      finishedAt: fic.finishedAt,
      modifiedAt: fic.modifiedAt,
      isDeleted: fic.isDeleted,
    );
  }

  Fic toFic() {
    return Fic(
      id: id,
      title: title,
      author: author,
      words: words,
      source: source,
      description: description,
      chapters: chapters,
      status: .fromValue(status),
      readStatus: .fromValue(readStatus),
      readChapter: readChapter,
      rating: rating,
      review: review,
      tags: tags,
      createdAt: createdAt,
      updatedAt: updatedAt,
      addedAt: addedAt,
      finishedAt: finishedAt,
      modifiedAt: modifiedAt,
      isDeleted: isDeleted,
    );
  }
}
