import 'package:cloud_firestore/cloud_firestore.dart';

class Fic {
  final String? id;
  final String addedBy;
  final String title;
  final String author;
  final int? chapters;
  final DateTime? created;
  final String? source;
  final String status;
  final String? description;
  final DateTime? updated;
  final List<String> tags;
  final int words;
  final String readStatus;
  final DateTime? finished;
  final DateTime added;

  Fic({
    required this.id,
    required this.addedBy,
    required this.title,
    required this.author,
    required this.chapters,
    required this.created,
    required this.source,
    required this.status,
    required this.description,
    required this.updated,
    required this.tags,
    required this.words,
    required this.readStatus,
    required this.finished,
    required this.added,
  });

  static DateTime? parseDateOrTimestamp(dynamic date) => date is Timestamp
      ? date.toDate()
      : date is String
      ? DateTime.parse(date)
      : date;

  factory Fic.fromJson(String id, Map<String, dynamic> json) => Fic(
    id: id,
    addedBy: json["addedBy"],
    title: json["title"],
    author: json["author"],
    chapters: json["chapters"],
    created: parseDateOrTimestamp(json["created"]),
    source: json["source"],
    status: json["status"],
    description: json["description"],
    updated: parseDateOrTimestamp(json["updated"]),
    tags: json["tags"].cast<String>(),
    words: json["words"],
    readStatus: json["readStatus"],
    finished: parseDateOrTimestamp(json["finished"]),
    added: parseDateOrTimestamp(json["added"])!,
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "addedBy": addedBy,
    "title": title,
    "author": author,
    "chapters": chapters,
    "created": created?.toIso8601String(),
    "source": source,
    "status": status,
    "description": description,
    "updated": updated?.toIso8601String(),
    "tags": tags,
    "words": words,
    "readStatus": readStatus,
    "finished": finished?.toIso8601String(),
    "added": added.toIso8601String(),
  };
}
