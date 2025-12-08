import 'package:cloud_firestore/cloud_firestore.dart';

class FicDoc {
  final String? id;
  final String addedBy;
  final String title;
  final String author;
  final String? authorUrl;
  final int? chapters;
  final DateTime? created;
  final String source;
  final String status;
  final String? summary;
  final DateTime? updated;
  final int words;
  final String readStatus;
  final DateTime? finished;
  final DateTime added;

  FicDoc({
    required this.id,
    required this.addedBy,
    required this.title,
    required this.author,
    required this.authorUrl,
    required this.chapters,
    required this.created,
    required this.source,
    required this.status,
    required this.summary,
    required this.updated,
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

  factory FicDoc.fromJson(String id, Map<String, dynamic> json) => FicDoc(
    id: id,
    addedBy: json["addedBy"],
    title: json["title"],
    author: json["author"],
    authorUrl: json["authorUrl"],
    chapters: json["chapters"],
    created: parseDateOrTimestamp(json["created"]),
    source: json["source"],
    status: json["status"],
    summary: json["summary"],
    updated: parseDateOrTimestamp(json["updated"]),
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
    "authorUrl": authorUrl,
    "chapters": chapters,
    "created": created?.toIso8601String(),
    "source": source,
    "status": status,
    "summary": summary,
    "updated": updated?.toIso8601String(),
    "words": words,
    "readStatus": readStatus,
    "finished": finished?.toIso8601String(),
    "added": added.toIso8601String(),
  };
}
