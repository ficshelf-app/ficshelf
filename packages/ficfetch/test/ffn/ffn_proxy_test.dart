import 'dart:convert';

import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/ffn/ffn_api_client.dart';
import 'package:ficfetch/src/ffn/ffn_proxy.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:test/test.dart';

const _proxyBase = 'https://proxy.test/';

void main() {
  group('isAllowedFfnProxyPath', () {
    test('allows the three app API paths, with or without a query', () {
      expect(isAllowedFfnProxyPath('/apn/login/v3'), isTrue);
      expect(isAllowedFfnProxyPath('/api/story/info?id=5782108'), isTrue);
      expect(isAllowedFfnProxyPath('/api/story/download/v2'), isTrue);
    });

    test('rejects every other path', () {
      expect(isAllowedFfnProxyPath('/api/user/delete'), isFalse);
      expect(isAllowedFfnProxyPath('/api/story/info/../../admin'), isFalse);
      expect(isAllowedFfnProxyPath('//evil.test/apn/login/v3'), isFalse);
    });
  });

  group('FfnApiClient.viaProxy', () {
    test('login relays credentials and returns the session token', () async {
      late Request relayed;
      final client = FfnApiClient.viaProxy(
        MockClient((request) async {
          relayed = request;
          return Response(
            jsonEncode({
              'Code': 0,
              'Data': jsonEncode({'TokenId': 'session-1'}),
            }),
            200,
            headers: {'x-error-code': '1'},
          );
        }),
        proxyBase: _proxyBase,
      );

      expect(await client.login('me@example.com', 'hunter2'), 'session-1');

      expect(relayed.method, 'POST');
      expect(relayed.url.toString(), 'https://proxy.test/ffn/api');
      final sent = jsonDecode(relayed.body) as Map<String, dynamic>;
      expect(sent['path'], '/apn/login/v3');
      expect(sent['fields'], containsPair('email', 'me@example.com'));
      expect(sent.containsKey('token'), isFalse);
    });

    test('forwards the session token and maps a rejected one', () async {
      late Request relayed;
      final client = FfnApiClient.viaProxy(
        MockClient((request) async {
          relayed = request;
          return Response('', 200, headers: {'x-error-code': '2'});
        }),
        proxyBase: _proxyBase,
      );

      await expectLater(
        client.fetchMetadata(
          'https://www.fanfiction.net/s/5782108/1/Story',
          sessionToken: 'stale',
        ),
        throwsA(isA<AuthRequiredException>()),
      );

      final sent = jsonDecode(relayed.body) as Map<String, dynamic>;
      expect(sent['path'], '/api/story/info?id=5782108');
      expect(sent['token'], 'stale');
      expect(sent.containsKey('fields'), isFalse);
    });

    test('turns a proxy failure into a FetchException', () {
      final client = FfnApiClient.viaProxy(
        MockClient((_) async => Response('{"error":"down"}', 502)),
        proxyBase: _proxyBase,
      );

      expect(
        client.login('me@example.com', 'hunter2'),
        throwsA(isA<FetchException>()),
      );
    });
  });
}
