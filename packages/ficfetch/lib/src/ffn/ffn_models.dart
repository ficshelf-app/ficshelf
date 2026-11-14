import 'dart:convert';
import 'dart:typed_data';

import '../exceptions.dart';
import '../models.dart';
import '../scrapers/common.dart';

/// The app API's obfuscated `In_Session` record.
class FfnSession {
  final String tokenId;
  final int? userId;
  final String? username;

  const FfnSession({required this.tokenId, this.userId, this.username});

  factory FfnSession.fromJson(Map<String, dynamic> json) => FfnSession(
    tokenId: json['f21471b'] as String,
    userId: (json['f21470a'] as num?)?.toInt(),
    username: json['f21472c'] as String?,
  );
}

class FfnChapter {
  final int index;
  final int hash;
  final String html;

  const FfnChapter({
    required this.index,
    required this.hash,
    required this.html,
  });
}

/// The `NeedDownloadStory` JSON header of a story download.
class FfnStoryMetadata {
  final int storyId;
  final String title;
  final String author;
  final String? summary;
  final int? chapterCount;
  final int? wordCount;
  final String? category;
  final List<String> characters;
  final String? published;
  final String? updated;
  final bool isComplete;

  const FfnStoryMetadata({
    required this.storyId,
    required this.title,
    required this.author,
    this.summary,
    this.chapterCount,
    this.wordCount,
    this.category,
    this.characters = const [],
    this.published,
    this.updated,
    this.isComplete = false,
  });

  factory FfnStoryMetadata.fromJson(Map<String, dynamic> json) {
    Object? pick(List<String> keys) =>
        keys.map((k) => json[k]).nonNulls.firstOrNull;
    String? isoDate(String key) {
      final epoch = json[key];
      return epoch == null ? null : isoFromTimestamp('$epoch');
    }

    final characters = json['characters'];
    return FfnStoryMetadata(
      storyId: (json['StoryId'] as num).toInt(),
      title: pick(['title', 'f21290a']) as String,
      author: pick(['author', 'userName', 'f21291b']) as String,
      summary: pick(['summary', 'description']) as String?,
      chapterCount: (json['chapters'] as num?)?.toInt(),
      wordCount: (json['words'] as num?)?.toInt(),
      category: pick(['category', 'catId'])?.toString(),
      characters: switch (characters) {
        List() => [for (final c in characters) '$c'],
        String() => [
          for (final c in characters.split(','))
            if (c.trim().isNotEmpty) c.trim(),
        ],
        _ => const [],
      },
      published: isoDate('publishDate'),
      updated: isoDate('updateDate'),
      isComplete: json['status'] == 1,
    );
  }
}

/// A decoded `POST /api/story/download/v2` response.
class FfnDownload {
  final FfnStoryMetadata metadata;
  final List<FfnChapter> chapters;

  const FfnDownload({required this.metadata, required this.chapters});

  /// Layout: `[u32le headerLen][JSON header]` then repeated
  /// `[u64le hash][u32le htmlLen][UTF-8 HTML]` until the end of the body.
  factory FfnDownload.parse(Uint8List body) {
    var offset = 0;
    Uint8List take(int length) {
      if (length < 0 || offset + length > body.length) {
        throw ParseException('FFN download truncated at byte $offset');
      }
      final slice = Uint8List.sublistView(body, offset, offset + length);
      offset += length;
      return slice;
    }

    int uint32() => ByteData.sublistView(take(4)).getUint32(0, Endian.little);
    int uint64() => ByteData.sublistView(take(8)).getUint64(0, Endian.little);

    final Map<String, dynamic> header;
    try {
      header = jsonDecode(utf8.decode(take(uint32()))) as Map<String, dynamic>;
    } on FormatException catch (e) {
      throw ParseException('FFN download header is not valid JSON: $e');
    }

    final chapters = <FfnChapter>[];
    while (offset < body.length) {
      final hash = uint64();
      final html = utf8.decode(take(uint32()));
      chapters.add(
        FfnChapter(index: chapters.length + 1, hash: hash, html: html),
      );
    }
    return FfnDownload(
      metadata: FfnStoryMetadata.fromJson(header),
      chapters: chapters,
    );
  }

  FicContent toFicContent() {
    final m = metadata;
    return FicContent(
      metadata: FicMetadata(
        title: m.title,
        author: m.author,
        source: 'https://www.fanfiction.net/s/${m.storyId}',
        wordCount: m.wordCount,
        chapterCount: m.chapterCount ?? chapters.length,
        tags: [if (m.category != null) m.category!, ...m.characters],
        createdDate: m.published,
        updatedDate: m.updated,
        site: Site.ffn,
        status: m.isComplete ? 'Completed' : 'Ongoing',
        description: m.summary,
      ),
      chapters: [
        for (final c in chapters)
          Chapter(index: c.index, title: 'Chapter ${c.index}', html: c.html),
      ],
    );
  }
}
