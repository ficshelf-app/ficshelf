import 'dart:typed_data';

enum Site { ao3, ffn, siye, wattpad }

class FicMetadata {
  final String title;
  final String author;
  final String source;
  final int? wordCount;
  final int? chapterCount;

  /// Freeform tags and genres: never fandoms, characters, pairings, or site
  /// ratings, warnings and categories.
  final List<String> tags;

  /// Romantic or platonic pairings, each as `A/B` (AO3: as the site writes it).
  final List<String> pairings;
  final List<String> fandoms;
  final List<String> characters;
  final String? createdDate;
  final String? updatedDate;
  final Site site;
  final String status;
  final String? description;

  const FicMetadata({
    required this.title,
    required this.author,
    required this.source,
    this.wordCount,
    this.chapterCount,
    required this.tags,
    this.pairings = const [],
    this.fandoms = const [],
    this.characters = const [],
    this.createdDate,
    this.updatedDate,
    required this.site,
    required this.status,
    this.description,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'author': author,
    'source': source,
    'wordCount': wordCount,
    'chapterCount': chapterCount,
    'tags': tags,
    'pairings': pairings,
    'fandoms': fandoms,
    'characters': characters,
    'createdDate': createdDate,
    'updatedDate': updatedDate,
    'site': site.name,
    'status': status,
    'description': description,
  };
}

/// Where a fetch was answered from.
enum FicSource { ffnApp, direct, proxy, fichub }

/// One chapter of a fic. [html] is the chapter body as raw site HTML.
class Chapter {
  final int index;
  final String title;
  final String html;

  const Chapter({required this.index, required this.title, required this.html});
}

/// A fic's metadata together with its full chapter text.
class FicContent {
  final FicMetadata metadata;
  final List<Chapter> chapters;

  const FicContent({required this.metadata, required this.chapters});
}

class FicEpub {
  final Uint8List bytes;
  final String fileName;
  final FicMetadata? metadata;

  const FicEpub({required this.bytes, required this.fileName, this.metadata});
}

/// Represents an authenticated session with AO3.
class Ao3AuthSession {
  final String sessionToken;
  final String? username;

  const Ao3AuthSession({required this.sessionToken, this.username});

  factory Ao3AuthSession.fromJson(Map<String, dynamic> json) => Ao3AuthSession(
    sessionToken: json['sessionToken'] as String,
    username: json['username'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'sessionToken': sessionToken,
    if (username != null) 'username': username,
  };
}
