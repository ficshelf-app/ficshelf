import 'dart:convert';
import 'dart:typed_data';

import '../exceptions.dart';
import '../models.dart';
import '../scrapers/common.dart';

const _completeStatusId = 2;
const _contentHashLength = 8;

/// Maps the `Story` object of a story download or `/api/story/info`.
///
/// [source] is the canonical story URL, so the same story gets the same
/// identity whichever site or API answered.
FicMetadata ffnStoryToMetadata(
  Map<String, dynamic> story, {
  required String source,
}) {
  if (story case {'Words': 0, 'DateSubmit': 0}) {
    throw const StoryNotFoundException('FanFiction.net story not found');
  }

  String? isoDate(String key) {
    final epoch = story[key];
    return epoch == null ? null : isoFromTimestamp('$epoch');
  }

  try {
    return FicMetadata(
      title: story['Title'] as String,
      author: story['UserName'] as String,
      source: source,
      wordCount: (story['Words'] as num?)?.toInt(),
      chapterCount: (story['Chapters'] as num?)?.toInt(),
      tags: [
        for (final key in ['GenreId1', 'GenreId2']) ?_genreById[story[key]],
      ],
      pairings: _pairings(story),
      fandoms: [
        for (final key in ['Category1', 'Category2'])
          ?(story[key] as String?).nullIfEmpty,
      ],
      characters: [
        for (final name
            in story['CharacterNames'] as List<dynamic>? ?? const [])
          '$name',
      ],
      createdDate: isoDate('DateSubmit'),
      updatedDate: isoDate('DateUpdate'),
      site: Site.ffn,
      status: story['StatusId'] == _completeStatusId ? 'Completed' : 'Ongoing',
      description: (story['Summary'] as String?).nullIfEmpty,
    );
  } on TypeError catch (e) {
    throw ParseException('Unexpected FFN story metadata: $e');
  }
}

/// `GenreId1/2` as the site names them. The site displays no genre for 0 or 1.
const _genreById = {
  2: 'Romance',
  3: 'Humor',
  4: 'Drama',
  5: 'Poetry',
  6: 'Adventure',
  7: 'Mystery',
  8: 'Horror',
  9: 'Parody',
  10: 'Angst',
  11: 'Supernatural',
  12: 'Suspense',
  13: 'Sci-Fi',
  14: 'Fantasy',
  15: 'Spiritual',
  16: 'Tragedy',
  17: 'Western',
  18: 'Crime',
  19: 'Family',
  20: 'Hurt/Comfort',
  21: 'Friendship',
};

/// Pairings from `Pairs`, a JSON string of character-id groups (`[[1,3],[8,7]]`).
///
/// `CharacterNames` lists the names of the non-zero `CharacterId1-4`, in order.
/// A group with an id that has no name is dropped rather than guessed at.
List<String> _pairings(Map<String, dynamic> story) {
  final pairs = story['Pairs'];
  if (pairs is! String || pairs.isEmpty) return const [];

  final ids = [
    for (var i = 1; i <= 4; i++)
      if (story['CharacterId$i'] case final int id when id != 0) id,
  ];
  final names = story['CharacterNames'] as List<dynamic>? ?? const [];
  if (ids.length != names.length) return const [];
  final nameById = {for (final (i, id) in ids.indexed) id: '${names[i]}'};

  return [
    for (final group in jsonDecode(pairs) as List<dynamic>)
      if ([for (final id in group as List<dynamic>) nameById[id]]
          case final members when !members.contains(null) && members.length > 1)
        members.join('/'),
  ];
}

/// Decodes a `POST /api/story/download/v2` response.
///
/// Layout: `[u32le headerLen][JSON {Story, Title[]}][u32le chapterCount]` then
/// `chapterCount` records of `[u64le hash][u32le htmlLen][UTF-8 HTML]`.
FicContent parseFfnDownload(Uint8List body, {required String source}) {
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

  final Map<String, dynamic> header;
  try {
    header = jsonDecode(utf8.decode(take(uint32()))) as Map<String, dynamic>;
  } on FormatException catch (e) {
    throw ParseException('FFN download header is not valid JSON: $e');
  }
  final story = header['Story'];
  if (story is! Map<String, dynamic>) {
    throw const ParseException('FFN download header has no Story');
  }

  final titles = header['Title'] as List<dynamic>? ?? const [];
  final chapters = <Chapter>[];
  try {
    for (var index = 1, count = uint32(); index <= count; index++) {
      take(_contentHashLength);
      chapters.add(
        Chapter(
          index: index,
          title: index <= titles.length
              ? '${titles[index - 1]}'
              : 'Chapter $index',
          html: utf8.decode(take(uint32())),
        ),
      );
    }
  } on FormatException catch (e) {
    throw ParseException('FFN download has invalid chapter text: $e');
  }
  return FicContent(
    metadata: ffnStoryToMetadata(story, source: source),
    chapters: chapters,
  );
}
