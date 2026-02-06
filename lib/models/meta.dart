import 'package:ficshelf/utils/convert_extension.dart';

class Meta {
  final String author;
  final String? authorUrl;
  final int? chapters;
  final DateTime? created;
  final String? description;
  final String source;
  final String? status;
  final List<String> tags;
  final String title;
  final DateTime? updated;
  final int words;

  Meta({
    required this.author,
    this.authorUrl,
    this.chapters,
    this.created,
    this.description,
    required this.source,
    this.status,
    required this.tags,
    required this.title,
    this.updated,
    required this.words,
  });

  factory Meta.fromJson(Map<String, dynamic> json) => Meta(
    author: json["author"],
    authorUrl: json["authorUrl"],
    chapters: json["chapters"],
    created: .parse(json["created"]),
    description: json["description"],
    source: json["source"],
    status: json["status"],
    tags: parseTags(json),
    title: json["title"],
    updated: .parse(json["updated"]),
    words: json["words"],
  );

  static List<String> parseTags(Map<String, dynamic> json) {
    if (Uri.parse(json["source"]).host.endsWith("fanfiction.net")) {
      final characters = json["rawExtendedMeta"]?["characters"];

      if (characters is! String) return [];

      final pattern = RegExp(r'\[([^\]]+)\]|([^,\]\s][^,\]]*[^,\]\s]?)');

      return [
        ?json["rawExtendedMeta"]?["raw_fandom"],
        ...?(json["rawExtendedMeta"]?["genres"] as String?)?.convert((e) => e.split("/")),
        ...pattern.allMatches(characters).map((match) {
          if (match.group(1) != null) {
            return match.group(1)!.replaceAll(', ', '/');
          }
          if (match.group(2) != null) {
            return match.group(2)!.trim();
          }

          return null;
        }).whereType<String>(),
      ];
    }

    if (Uri.parse(json["source"]).host.endsWith("archiveofourown.org")) {
      return [
        ...?json["rawExtendedMeta"]?["fandom"],
        ...?json["rawExtendedMeta"]?["freeform"],
        ...?json["rawExtendedMeta"]?["relationship"],
        ...?json["rawExtendedMeta"]?["character"],
        ...?json["rawExtendedMeta"]?["category"],
      ];
    }

    if (Uri.parse(json["source"]).host.endsWith("siye.co.uk")) {
      return ["Harry Potter", "Harry Potter/Ginny Weasley"];
    }

    return [];
  }

  Map<String, dynamic> toJson() => {
    "author": author,
    "authorUrl": authorUrl,
    "chapters": chapters,
    "created": created?.toIso8601String(),
    "description": description,
    "source": source,
    "status": status,
    "tags": tags,
    "title": title,
    "updated": updated?.toIso8601String(),
    "words": words,
  };
}
