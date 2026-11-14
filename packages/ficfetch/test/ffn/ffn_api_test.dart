import 'dart:convert';
import 'dart:typed_data';

import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/ffn/ffn_api_client.dart';
import 'package:ficfetch/src/ffn/ffn_models.dart';
import 'package:ficfetch/src/models.dart';
import 'package:test/test.dart';

Uint8List downloadBody(
  Map<String, Object?> header,
  List<(int, String)> chapters,
) {
  final out = BytesBuilder();
  void addUint32(int v) => out.add(
    (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List(),
  );
  void addUint64(int v) => out.add(
    (ByteData(8)..setUint64(0, v, Endian.little)).buffer.asUint8List(),
  );

  final headerBytes = utf8.encode(jsonEncode(header));
  addUint32(headerBytes.length);
  out.add(headerBytes);
  addUint32(chapters.length);
  for (final (hash, html) in chapters) {
    final htmlBytes = utf8.encode(html);
    addUint64(hash);
    addUint32(htmlBytes.length);
    out.add(htmlBytes);
  }
  return out.toBytes();
}

void main() {
  final header = {
    'Story': {
      '_id': 5782108,
      'UserName': 'Some Author',
      'Category1': 'Harry Potter',
      'Category2': '',
      'Title': 'A Story',
      'Summary': 'It happens.',
      'Chapters': 2,
      'Words': 12345,
      'StatusId': 2,
      'DateSubmit': 1262304000,
      'DateUpdate': 1293840000,
      'CharacterNames': ['Harry P.', 'Hermione G.'],
    },
    'Title': ['First', 'Second'],
  };

  group('FfnDownload.parse', () {
    test('reads the metadata header and every chapter', () {
      final download = FfnDownload.parse(
        downloadBody(header, [
          (1, '<p>One é</p>'),
          (0xFFFFFFFFFFFF, '<p>Two</p>'),
        ]),
      );

      expect(download.metadata.storyId, 5782108);
      expect(download.metadata.title, 'A Story');
      expect(download.chapters.map((c) => c.index), [1, 2]);
      expect(download.chapters.map((c) => c.title), ['First', 'Second']);
      expect(download.chapters.map((c) => c.html), [
        '<p>One é</p>',
        '<p>Two</p>',
      ]);
      expect(download.chapters.map((c) => c.hash), [1, 0xFFFFFFFFFFFF]);
    });

    test('rejects a body truncated mid-chapter', () {
      final body = downloadBody(header, [(1, '<p>One</p>')]);
      expect(
        () => FfnDownload.parse(body.sublist(0, body.length - 3)),
        throwsA(isA<ParseException>()),
      );
    });

    test('reports a header without a Story as a ParseException', () {
      expect(
        () => FfnDownload.parse(downloadBody({'Title': <String>[]}, [])),
        throwsA(isA<ParseException>()),
      );
    });

    test('reports a Story missing required fields as a ParseException', () {
      expect(
        () => FfnStoryMetadata.fromJson({'_id': 1}),
        throwsA(isA<ParseException>()),
      );
    });

    test('maps onto FicContent', () {
      final content = FfnDownload.parse(
        downloadBody(header, [(1, '<p>One</p>'), (2, '<p>Two</p>')]),
      ).toFicContent();

      final meta = content.metadata;
      expect(meta.title, 'A Story');
      expect(meta.author, 'Some Author');
      expect(meta.source, 'https://www.fanfiction.net/s/5782108');
      expect(meta.site, Site.ffn);
      expect(meta.status, 'Completed');
      expect(meta.wordCount, 12345);
      expect(meta.chapterCount, 2);
      expect(meta.description, 'It happens.');
      expect(meta.createdDate, '2010-01-01');
      expect(meta.updatedDate, '2011-01-01');
      expect(meta.tags, ['Harry Potter', 'Harry P.', 'Hermione G.']);
      expect(content.chapters.map((c) => (c.index, c.title)), [
        (1, 'First'),
        (2, 'Second'),
      ]);
      expect(content.chapters.first.html, '<p>One</p>');
    });

    test('lists both fandoms of a crossover and marks in-progress fics', () {
      final story = {
        ...(header['Story'] as Map<String, Object?>),
        'Category2': 'Naruto',
        'StatusId': 1,
      };
      final meta = FfnDownload.parse(
        downloadBody({...header, 'Story': story}, [(1, 'a'), (2, 'b')]),
      ).toFicContent().metadata;

      expect(meta.status, 'Ongoing');
      expect(meta.tags.take(2), ['Harry Potter', 'Naruto']);
    });
  });

  group('FfnSession.fromJson', () {
    test('reads the wire-format fields', () {
      final session = FfnSession.fromJson({
        'UserId': 42,
        'TokenId': 'token-123',
        'UserName': 'penname',
        'ImageId': 0,
      });
      expect(session.tokenId, 'token-123');
      expect(session.userId, 42);
      expect(session.username, 'penname');
    });

    test('reads the obfuscated fields used by the deep link', () {
      final session = FfnSession.fromJson({
        'f21470a': 42,
        'f21471b': 'token-123',
        'f21472c': 'penname',
      });
      expect(session.tokenId, 'token-123');
      expect(session.userId, 42);
      expect(session.username, 'penname');
    });
  });

  group('throwIfFfnError', () {
    test('passes on success', () {
      throwIfFfnError({'x-error-code': '0'}, Uint8List(0));
    });

    test('trusts the envelope Code over a non-zero header on success', () {
      final body = Uint8List.fromList(utf8.encode('{"Code":0,"Data":"{}"}'));
      throwIfFfnError({'x-error-code': '1'}, body);
    });

    test('maps the auth error code to AuthRequiredException', () {
      expect(
        () => throwIfFfnError({'x-error-code': '2'}, Uint8List(0)),
        throwsA(isA<AuthRequiredException>()),
      );
    });

    test('surfaces the server message for a general error', () {
      final body = Uint8List.fromList(utf8.encode('{"Code":1,"Data":"Nope"}'));
      expect(
        () => throwIfFfnError({'x-error-code': '1'}, body),
        throwsA(
          isA<FetchException>().having(
            (e) => e.message,
            'message',
            contains('Nope'),
          ),
        ),
      );
    });
  });
}
