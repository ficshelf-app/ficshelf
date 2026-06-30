import 'dart:io';

import 'package:http/http.dart';
import 'package:test/test.dart';

import 'package:ficfetch/src/ficfetch_client.dart';
import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/models.dart';

String _fixture(String name) =>
    File('test/fixtures/$name').readAsStringSync();

/// A stub HTTP client that returns fixture HTML based on the request URL.
class _StubClient extends BaseClient {
  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final url = request.url.toString();
    String body;
    int statusCode = 200;

    if (url.contains('archiveofourown.org')) {
      body = _fixture('ao3_16957743.html');
    } else if (url.contains('fanfiction.net')) {
      body = _fixture('ffn_5782108.html');
    } else if (url.contains('viewuser.php')) {
      body = _fixture('siye_author_130812.html');
    } else if (url.contains('siye.co.uk')) {
      body = _fixture('siye_130812.html');
    } else {
      statusCode = 404;
      body = 'Not Found';
    }

    return StreamedResponse(
      Stream.value(body.codeUnits),
      statusCode,
      contentLength: body.length,
      request: request,
    );
  }
}

void main() {
  late FicfetchClient client;

  setUp(() {
    client = FicfetchClient(_StubClient());
  });

  test('fetches AO3 metadata', () async {
    final meta = await client.fetchMetadata(
      'https://archiveofourown.org/works/16957743',
    );
    expect(meta.title, 'for as long as you need us');
    expect(meta.site, Site.ao3);
  });

  test('fetches FFN metadata', () async {
    final meta = await client.fetchMetadata(
      'https://www.fanfiction.net/s/5782108/1/',
    );
    expect(meta.title, 'Harry Potter and the Methods of Rationality');
    expect(meta.site, Site.ffn);
  });

  test('fetches SIYE metadata', () async {
    final meta = await client.fetchMetadata(
      'https://siye.co.uk/viewstory.php?sid=130812',
    );
    expect(meta.title, 'What the Room Required');
    expect(meta.site, Site.siye);
  });

  test('rejects unsupported URL', () async {
    expect(
      () => client.fetchMetadata('https://example.com/story/123'),
      throwsA(isA<UnsupportedUrlError>()),
    );
  });

  test('ignores AO3 session token on non-AO3 URL', () async {
    // Session tokens are silently ignored for non-AO3 sites.
    final meta = await client.fetchMetadata(
      'https://www.fanfiction.net/s/5782108/1/',
      ao3SessionToken: 'abc123',
    );
    expect(meta.site, Site.ffn);
  });

  test('rejects invalid AO3 session token format', () async {
    expect(
      () => client.fetchMetadata(
        'https://archiveofourown.org/works/12345',
        ao3SessionToken: 'bad token!',
      ),
      throwsA(isA<UnsupportedUrlError>()),
    );
  });
}
