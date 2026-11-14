@Tags(['live'])
library;

import 'dart:io';

import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/ffn/ffn_api_client.dart';
import 'package:ficfetch/src/ffn/ffn_transport.dart';
import 'package:test/test.dart';

void main() {
  test('connects and receives the server HTTP/2 SETTINGS', () async {
    final transport = await FfnTransport.connect();
    addTearDown(transport.close);

    expect(transport.connection.isOpen, isTrue);
  });

  test('server rejects a bogus session token as an auth error', () {
    expect(
      const FfnApiClient().downloadStory(5782108, sessionToken: 'bogus'),
      throwsA(isA<AuthRequiredException>()),
    );
  });

  test('server rejects an unknown account as an auth failure', () {
    expect(
      const FfnApiClient().login('ficshelf-probe-nobody@example.com', 'x'),
      throwsA(isA<AuthFailedException>()),
    );
  });

  final email = Platform.environment['FFN_EMAIL'];
  final password = Platform.environment['FFN_PASSWORD'];
  test(
    'logs in and downloads a whole story',
    () async {
      const client = FfnApiClient();
      final session = await client.login(email!, password!);
      final content = await client.downloadStory(
        5782108,
        sessionToken: session.tokenId,
      );

      final info = await client.fetchMetadata(
        5782108,
        sessionToken: session.tokenId,
      );

      expect(info.title, content.metadata.title);
      expect(info.chapterCount, content.metadata.chapterCount);
      expect(content.metadata.title, contains('Methods of Rationality'));
      expect(content.chapters, hasLength(content.metadata.chapterCount!));
      expect(content.chapters.first.html, startsWith('<p>'));
    },
    skip: email == null || password == null
        ? 'set FFN_EMAIL and FFN_PASSWORD'
        : null,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
