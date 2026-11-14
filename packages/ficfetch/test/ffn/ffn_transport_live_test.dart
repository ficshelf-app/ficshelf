@Tags(['live'])
library;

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
}
