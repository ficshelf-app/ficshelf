import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/wattpad.dart';

import '../test_helper.dart';

Map<String, dynamic> _story() =>
    jsonDecode(fixture('wattpad_43890942.json')) as Map<String, dynamic>;

List<int> _zip(Map<String, String> entries) {
  final archive = Archive();
  entries.forEach(
    (name, text) => archive.addFile(ArchiveFile.string(name, text)),
  );
  return ZipEncoder().encodeBytes(archive);
}

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

void main() {
  test('parses a story payload', () {
    final meta = parseWattpad(_story());

    expect(meta.title, 'How You Get the Girl |Harry Potter|');
    expect(meta.author, 'themaraudeers');
    expect(meta.source, 'https://www.wattpad.com/story/43890942');
    expect(meta.chapterCount, 17);
    expect(meta.wordCount, 29446);
    expect(meta.createdDate, '2015-07-04');
    expect(meta.updatedDate, '2015-08-05');
    expect(meta.status, 'Completed');
    expect(meta.site, Site.wattpad);
    expect(meta.tags.first, 'Fanfiction');
    expect(meta.tags, containsAll(['harrypotter', 'ravenclaw']));
    expect(meta.tags, isNot(contains('Mature')));
    expect(meta.description, startsWith('❝I want you for worse'));
  });

  test('tags mature stories', () {
    final meta = parseWattpad({..._story(), 'mature': true});

    expect(meta.tags.last, 'Mature');
  });

  test('rejects a payload that is not a story', () {
    expect(
      () => parseWattpad({'error': 'nope'}),
      throwsA(isA<ParseException>()),
    );
  });

  test('resolves a chapter URL to its story in one request', () async {
    final requests = <Uri>[];
    final client = MockClient((request) async {
      requests.add(request.url);
      return _json({'group': _story()});
    });

    final meta = await fetchWattpad(
      client,
      'https://www.wattpad.com/144935003',
    );

    expect(requests.single.path, '/api/v3/story_parts/144935003');
    expect(requests.single.queryParameters['fields'], startsWith('group('));
    expect(meta.source, 'https://www.wattpad.com/story/43890942');
  });

  test('reports a missing story as not found', () {
    final client = MockClient(
      (_) async => http.Response(fixture('wattpad_not_found.json'), 400),
    );

    expect(
      fetchWattpad(client, 'https://www.wattpad.com/story/9999999999'),
      throwsA(isA<StoryNotFoundException>()),
    );
  });

  test('reports any other 400 as a failed fetch', () {
    final client = MockClient(
      (_) async =>
          _json({'error_code': 1001, 'error_type': 'InvalidEndpoint'}, 400),
    );

    expect(
      fetchWattpad(client, 'https://www.wattpad.com/story/43890942'),
      throwsA(
        isA<FetchException>()
            .having((e) => e.statusCode, 'statusCode', 400)
            .having((e) => e.site, 'site', Site.wattpad),
      ),
    );
  });

  group('parseWattpadChapters', () {
    final story = {
      'parts': [
        {'id': 11, 'title': 'Prologue'},
        {'id': 12, 'title': 'Locked'},
        {'id': 10, 'title': 'Epilogue'},
      ],
    };

    test('orders chapters by the parts list, not the zip', () {
      final chapters = parseWattpadChapters(
        story,
        _zip({
          '10': '<p>end</p>',
          '99': '<p>deleted part</p>',
          '12': fixture('wattpad_paid_placeholder.html'),
          '11': '<p>start</p>',
        }),
      );

      expect(chapters.map((c) => c.index), [1, 2, 3]);
      expect(chapters.map((c) => c.title), ['Prologue', 'Locked', 'Epilogue']);
      expect(chapters.first.html, '<p>start</p>');
      expect(chapters.last.html, '<p>end</p>');
    });

    test('replaces locked paid chapters with a notice', () {
      final chapters = parseWattpadChapters(
        story,
        _zip({
          '10': '<p>end</p>',
          '11': '<p>start</p>',
          '12': fixture('wattpad_paid_placeholder.html'),
        }),
      );

      expect(chapters[1].html, contains('Paid Stories program'));
      expect(chapters[1].html, isNot(contains('my.w.tt')));
    });

    test('fails when a listed part is missing from the zip', () {
      expect(
        () => parseWattpadChapters(story, _zip({'11': '<p>start</p>'})),
        throwsA(isA<ParseException>()),
      );
    });
  });

  test('fetchWattpadContent downloads the whole story as one zip', () async {
    final requests = <Uri>[];
    final client = MockClient((request) async {
      requests.add(request.url);
      if (request.url.path == '/apiv2/') {
        return http.Response.bytes(
          _zip({
            for (final part in _story()['parts'] as List)
              '${part['id']}': '<p>${part['title']}</p>',
          }),
          200,
        );
      }
      return _json(_story());
    });

    final content = await fetchWattpadContent(
      client,
      'https://www.wattpad.com/story/43890942',
    );

    expect(requests, hasLength(2));
    expect(requests.last.queryParameters, {
      'm': 'storytext',
      'group_id': '43890942',
      'output': 'zip',
    });
    expect(content.chapters, hasLength(17));
    expect(content.chapters[1].html, '<p>Prologue</p>');
  });

  test('fetches live content', () async {
    final client = http.Client();
    addTearDown(client.close);

    final content = await fetchWattpadContent(
      client,
      'https://www.wattpad.com/144935003',
    );

    expect(content.chapters, hasLength(content.metadata.chapterCount));
    expect(content.chapters[1].title, 'Prologue');
    expect(content.chapters[1].html, contains('<p data-p-id='));
  }, tags: 'live');

  test('fetches live metadata', () async {
    final client = http.Client();
    addTearDown(client.close);

    final meta = await fetchWattpad(
      client,
      'https://www.wattpad.com/story/43890942',
    );

    expect(meta.title, contains('How You Get the Girl'));
    expect(meta.chapterCount, greaterThan(10));
  }, tags: 'live');
}
