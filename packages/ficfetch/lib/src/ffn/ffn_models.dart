import 'dart:convert';
import 'dart:typed_data';

import '../exceptions.dart';
import '../models.dart';
import '../scrapers/common.dart';
import '../scrapers/internal.dart';

/// The app API's obfuscated `In_Session` record.
class FfnSession {
  final String tokenId;
  final int? userId;
  final String? username;

  const FfnSession({required this.tokenId, this.userId, this.username});

  /// Accepts the wire names (`TokenId`, from `/apn/login/v3`) and the
  /// obfuscated ones the `potato_logic` deep link is documented to use.
  factory FfnSession.fromJson(Map<String, dynamic> json) => FfnSession(
    tokenId: (json['TokenId'] ?? json['f21471b']) as String,
    userId: ((json['UserId'] ?? json['f21470a']) as num?)?.toInt(),
    username: (json['UserName'] ?? json['f21472c']) as String?,
  );
}

class FfnChapter {
  final int index;
  final String title;
  final int hash;
  final String html;

  const FfnChapter({
    required this.index,
    required this.title,
    required this.hash,
    required this.html,
  });
}

/// The `Story` object of a story download header.
class FfnStoryMetadata {
  static const _completeStatusId = 2;

  final int storyId;
  final String title;
  final String author;
  final String? summary;
  final int? chapterCount;
  final int? wordCount;
  final List<String> fandoms;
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
    this.fandoms = const [],
    this.characters = const [],
    this.published,
    this.updated,
    this.isComplete = false,
  });

  factory FfnStoryMetadata.fromJson(Map<String, dynamic> json) {
    String? isoDate(String key) {
      final epoch = json[key];
      return epoch == null ? null : isoFromTimestamp('$epoch');
    }

    try {
      return FfnStoryMetadata(
        storyId: (json['_id'] as num).toInt(),
        title: json['Title'] as String,
        author: json['UserName'] as String,
        summary: (json['Summary'] as String?).nullIfEmpty,
        chapterCount: (json['Chapters'] as num?)?.toInt(),
        wordCount: (json['Words'] as num?)?.toInt(),
        fandoms: [
          for (final key in ['Category1', 'Category2'])
            ?(json[key] as String?).nullIfEmpty,
        ],
        characters: [
          for (final name
              in json['CharacterNames'] as List<dynamic>? ?? const [])
            '$name',
        ],
        published: isoDate('DateSubmit'),
        updated: isoDate('DateUpdate'),
        isComplete: json['StatusId'] == _completeStatusId,
      );
    } on TypeError catch (e) {
      throw ParseException('Unexpected FFN story metadata: $e');
    }
  }

  FicMetadata toFicMetadata() => FicMetadata(
    title: title,
    author: author,
    source: 'https://www.fanfiction.net/s/$storyId',
    wordCount: wordCount,
    chapterCount: chapterCount,
    tags: [...fandoms, ...characters],
    createdDate: published,
    updatedDate: updated,
    site: Site.ffn,
    status: isComplete ? 'Completed' : 'Ongoing',
    description: summary,
  );
}

/// A decoded `POST /api/story/download/v2` response.
class FfnDownload {
  final FfnStoryMetadata metadata;
  final List<FfnChapter> chapters;

  const FfnDownload({required this.metadata, required this.chapters});

  /// Layout: `[u32le headerLen][JSON {Story, Title[]}][u32le chapterCount]`
  /// then `chapterCount` records of `[u64le hash][u32le htmlLen][UTF-8 HTML]`.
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

    final titles = header['Title'] as List<dynamic>? ?? const [];
    final chapters = <FfnChapter>[
      for (var index = 1, count = uint32(); index <= count; index++)
        FfnChapter(
          index: index,
          title: index <= titles.length
              ? '${titles[index - 1]}'
              : 'Chapter $index',
          hash: uint64(),
          html: utf8.decode(take(uint32())),
        ),
    ];
    final story = header['Story'];
    if (story is! Map<String, dynamic>) {
      throw const ParseException('FFN download header has no Story');
    }
    return FfnDownload(
      metadata: FfnStoryMetadata.fromJson(story),
      chapters: chapters,
    );
  }

  FicContent toFicContent() => FicContent(
    metadata: metadata.toFicMetadata(),
    chapters: [
      for (final c in chapters)
        Chapter(index: c.index, title: c.title, html: c.html),
    ],
  );
}
