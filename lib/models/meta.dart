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
    created: DateTime.parse(json["created"]),
    description: json["description"],
    source: json["source"],
    status: json["status"],
    tags: [
      // FFN
      ...r'\[(\w+,\w+\)]'
          .allMatches(json["rawExtendedMeta"]?["characters"]?.toString() ?? "")
          .map((match) => match[1])
          .where((value) => value != null)
          .cast<String>()
          .map((pair) => pair.replaceAll(", ", "/")),
      // AO3
      ...(json["rawExtendedMeta"]?["category"] is List<dynamic>
          ? (json["rawExtendedMeta"]?["category"])
          : []),
      ...(json["rawExtendedMeta"]?["freeform"] ?? []),
      ...(json["rawExtendedMeta"]?["relationship"] ?? []),
    ],
    title: json["title"],
    updated: DateTime.parse(json["updated"]),
    words: json["words"],
  );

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
