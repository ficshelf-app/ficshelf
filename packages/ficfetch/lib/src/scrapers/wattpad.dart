import 'dart:convert';

import 'package:http/http.dart';

import '../exceptions.dart';
import '../models.dart';
import '../normalize.dart';
import 'common.dart';

const _storyFields =
    'id,title,user(name),description,completed,mature,tags,categories,'
    'createDate,lastPublishedPart(createDate),numParts,parts(id,title,wordCount)';

/// Wattpad's `/api/v3/categories`, which rarely changes. Id 0 means none.
const _categories = {
  1: 'Teen Fiction',
  2: 'Poetry',
  3: 'Fantasy',
  4: 'Romance',
  5: 'Science Fiction',
  6: 'Fanfiction',
  7: 'Humor',
  8: 'Mystery / Thriller',
  9: 'Horror',
  10: 'Classics',
  11: 'Adventure',
  12: 'Paranormal',
  13: 'Spiritual',
  14: 'Action',
  16: 'Non-Fiction',
  17: 'Short Story',
  18: 'Vampire',
  19: 'Random',
  21: 'General Fiction',
  22: 'Werewolf',
  23: 'Historical Fiction',
  24: 'ChickLit',
};

/// Parses a Wattpad `/api/v3/stories/{id}` payload into [FicMetadata].
FicMetadata parseWattpad(Map<String, dynamic> story) {
  if (story case {
    'id': final String id,
    'title': final String title,
    'user': {'name': final String author},
    'parts': final List<dynamic> parts,
  }) {
    final wordCounts = [
      for (final part in parts)
        if (part case {'wordCount': final int words}) words,
    ];
    final createdDate = _day(story['createDate']);
    return FicMetadata(
      title: title,
      author: author,
      source: 'https://www.wattpad.com/story/$id',
      wordCount: wordCounts.isEmpty ? null : wordCounts.reduce((a, b) => a + b),
      chapterCount: story['numParts'] as int? ?? parts.length,
      tags: [
        for (final category in story['categories'] as List? ?? const [])
          ?_categories[category],
        ...(story['tags'] as List? ?? const []).cast<String>(),
        if (story['mature'] == true) 'Mature',
      ],
      createdDate: createdDate,
      updatedDate: switch (story['lastPublishedPart']) {
        {'createDate': final String date} => _day(date),
        _ => createdDate,
      },
      site: Site.wattpad,
      status: story['completed'] == true ? 'Completed' : 'Ongoing',
      description: (story['description'] as String?)?.trim().nullIfEmpty,
    );
  }
  throw ParseException('Unrecognised Wattpad story payload');
}

String? _day(Object? timestamp) => timestamp is String && timestamp.length >= 10
    ? timestamp.substring(0, 10)
    : null;

/// Fetches a Wattpad story's metadata in one request, from a story URL or a
/// chapter URL.
Future<FicMetadata> fetchWattpad(Client client, String url) async =>
    parseWattpad(await _fetchStory(client, url));

Future<Map<String, dynamic>> _fetchStory(Client client, String url) async {
  final (:canonicalUrl, site: _, :id) = normalizeUrl(url);
  final isChapter = !canonicalUrl.contains('/story/');
  final uri = Uri.https(
    'www.wattpad.com',
    isChapter ? '/api/v3/story_parts/$id' : '/api/v3/stories/$id',
    {'fields': isChapter ? 'group($_storyFields)' : _storyFields},
  );
  final json = _decodeJson(await _get(client, uri));
  return switch (json) {
    {'group': final Map<String, dynamic> story} when isChapter => story,
    final Map<String, dynamic> story when !isChapter => story,
    _ => throw ParseException('Unrecognised Wattpad story payload'),
  };
}

Object? _decodeJson(Response response) {
  try {
    return jsonDecode(decodeBody(response));
  } on FormatException {
    return null;
  }
}

/// GETs [uri], reporting Wattpad's "not found" answers, which come as HTTP 400
/// with an error code in the body, as [StoryNotFoundException].
Future<Response> _get(Client client, Uri uri) async {
  final response = await retryWithBackoff(() => client.get(uri));
  return switch (response.statusCode) {
    200 => response,
    400 when _isMissing(response) => throw StoryNotFoundException(
      'Wattpad story not found',
    ),
    final status => throw FetchException(
      isRateLimited(response)
          ? 'Wattpad rate limited the request (HTTP 429). Retry later.'
          : 'Wattpad returned status $status',
      statusCode: status,
      site: Site.wattpad,
    ),
  };
}

bool _isMissing(Response response) => switch (_decodeJson(response)) {
  {'error_code': 1017 || 1020} || {'code': 463} => true,
  _ => false,
};
