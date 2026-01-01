import 'package:ficshelf/models/enums.dart';

class Fic {
  final int? id;
  final String user;
  final String title;
  final String author;
  final int words;
  final String? source;
  final String? description;
  final int? chapters;
  final FicStatus status;
  final ReadStatus readStatus;
  final int? readChapter;
  final int? rating;
  final String? review;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime addedAt;
  final DateTime? finishedAt;
  final List<String> tags;

  Fic({
    required this.id,
    required this.user,
    required this.title,
    required this.author,
    required this.words,
    required this.source,
    required this.description,
    required this.chapters,
    required this.status,
    required this.readStatus,
    required this.readChapter,
    required this.rating,
    required this.review,
    required this.createdAt,
    required this.updatedAt,
    required this.addedAt,
    required this.finishedAt,
    required this.tags,
  });

  static DateTime? parseDateOrTimestamp(dynamic date) =>
      date is String ? DateTime.parse(date) : date;

  factory Fic.fromJson(Map<String, dynamic> json) => Fic(
    id: json['id'],
    user: json["user"],
    title: json["title"],
    author: json["author"],
    words: json["words"],
    source: json["source"],
    description: json["description"],
    chapters: json["chapters"],
    status: .fromValue(json["status"]),
    readStatus: .fromValue(json["read_status"]),
    readChapter: json["read_chapter"],
    rating: json["rating"],
    review: json["review"],
    createdAt: parseDateOrTimestamp(json["created_at"]),
    updatedAt: parseDateOrTimestamp(json["updated_at"]),
    addedAt: parseDateOrTimestamp(json["added_at"])!,
    finishedAt: parseDateOrTimestamp(json["finished_at"]),
    tags: json["tags"].cast<String>(),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "user": user,
    "title": title,
    "author": author,
    "words": words,
    "source": source,
    "description": description,
    "chapters": chapters,
    "status": status.value,
    "read_status": readStatus.value,
    "read_chapter": readChapter,
    "rating": rating,
    "review": review,
    "created_at": createdAt?.toIso8601String(),
    "updated_at": updatedAt?.toIso8601String(),
    "added_at": addedAt.toIso8601String(),
    "finished_at": finishedAt?.toIso8601String(),
    "tags": tags,
  };
}
