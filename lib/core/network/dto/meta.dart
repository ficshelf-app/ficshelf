import 'package:ficfetch/ficfetch.dart';

class Meta {
  new({
    required this.author,
    required this.source,
    required this.tags,
    required this.title,
    required this.words,
    this.pairings = const [],
    this.authorUrl,
    this.chapters,
    this.created,
    this.description,
    this.status,
    this.updated,
  });

  factory fromJson(Map<String, dynamic> json) => Meta(
    author: json['author'] as String,
    chapters: (json['chapter_count'] as num?)?.toInt(),
    created: _parseDate(json['created_date'] as String?),
    description: json['description'] as String?,
    pairings: (json['pairings'] as List<dynamic>?)?.cast<String>() ?? const [],
    // FicFetch payloads key the origin as "url"; synced payloads use "source".
    source: (json['source'] ?? json['url']) as String? ?? '',
    status: _normalizeStatus(json['status'] as String?),
    tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? const [],
    title: json['title'] as String,
    updated: _parseDate(json['updated_date'] as String?),
    words: (json['word_count'] as num?)?.toInt() ?? 0,
  );

  factory fromFicMetadata(FicMetadata m) => Meta(
    author: m.author,
    chapters: m.chapterCount,
    created: _parseDate(m.createdDate),
    description: m.description,
    pairings: m.pairings,
    source: m.source,
    status: _normalizeStatus(m.status),
    tags: m.tags,
    title: m.title,
    updated: _parseDate(m.updatedDate),
    words: m.wordCount ?? 0,
  );
  final String author;
  final String? authorUrl;
  final int? chapters;
  final DateTime? created;
  final String? description;
  final List<String> pairings;
  final String source;
  final String? status;
  final List<String> tags;
  final String title;
  final DateTime? updated;
  final int words;

  static DateTime? _parseDate(String? value) =>
      value == null || value.isEmpty ? null : .parse(value);

  static String? _normalizeStatus(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final lower = value.trim().toLowerCase();
    return lower == 'completed'
        ? 'complete'
        : lower == 'ongoing'
        ? 'ongoing'
        : lower;
  }

  Map<String, dynamic> toJson() => {
    'author': author,
    'authorUrl': authorUrl,
    'chapters': chapters,
    'created': created?.toIso8601String(),
    'description': description,
    'pairings': pairings,
    'source': source,
    'status': status,
    'tags': tags,
    'title': title,
    'updated': updated?.toIso8601String(),
    'words': words,
  };
}
