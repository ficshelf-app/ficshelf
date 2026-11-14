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
    'StoryId': 5782108,
    'title': 'A Story',
    'author': 'Some Author',
    'summary': 'It happens.',
    'chapters': 2,
    'words': 12345,
    'category': 'Harry Potter',
    'characters': 'Harry P., Hermione G.',
    'publishDate': 1262304000,
    'updateDate': 1293840000,
    'status': 1,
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
        (1, 'Chapter 1'),
        (2, 'Chapter 2'),
      ]);
      expect(content.chapters.first.html, '<p>One</p>');
    });
  });

  group('FfnSession.fromJson', () {
    test('reads the obfuscated In_Session fields', () {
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
