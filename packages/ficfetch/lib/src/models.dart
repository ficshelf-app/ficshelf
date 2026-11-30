import 'dart:typed_data';

enum Site { ao3, ffn, siye }

class FicMetadata {
  final String title;
  final String author;
  final String source;
  final int? wordCount;
  final int? chapterCount;
  final List<String> tags;

  /// Romantic or platonic pairings, each as `A/B` (AO3: as the site writes it).
  /// Never repeated in [tags].
  final List<String> pairings;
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
    this.createdDate,
    this.updatedDate,
    required this.site,
    required this.status,
    this.description,
  });

  factory FicMetadata.fromJson(Map<String, dynamic> json) => FicMetadata(
    title: json['title'] as String,
    author: json['author'] as String,
    source: json['source'] as String,
    wordCount: (json['wordCount'] as num?)?.toInt(),
    chapterCount: (json['chapterCount'] as num?)?.toInt(),
    tags:
        (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
        const [],
    pairings:
        (json['pairings'] as List<dynamic>?)
            ?.map((e) => e as String)
            .toList() ??
        const [],
    createdDate: json['createdDate'] as String?,
    updatedDate: json['updatedDate'] as String?,
    site: Site.values.byName(json['site'] as String),
    status: json['status'] as String,
    description: json['description'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'author': author,
    'source': source,
    'wordCount': wordCount,
    'chapterCount': chapterCount,
    'tags': tags,
    'pairings': pairings,
    'createdDate': createdDate,
    'updatedDate': updatedDate,
    'site': site.name,
    'status': status,
    'description': description,
  };
}

/// Where a fetch was answered from.
enum FicSource {
  ffnApp('the FanFiction.net app'),
  direct('the original site'),
  proxy('the original site'),
  fichub('FicHub');

  const FicSource(this.label);

  /// Reads naturally after "from": "Fetched from the original site."
  final String label;
}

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
