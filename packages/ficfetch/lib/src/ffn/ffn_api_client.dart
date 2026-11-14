import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http2/transport.dart';

import '../exceptions.dart';
import '../models.dart';
import 'ffn_crypto.dart';
import 'ffn_models.dart';
import 'ffn_transport.dart';

const _requestTimeout = Duration(seconds: 30);

/// Maps the `x-error-code` response header (HTTP 200 even on failure) to
/// exceptions.
void throwIfFfnError(Map<String, String> headers, Uint8List body) {
  switch (headers['x-error-code']) {
    case null || '0':
      return;
    case '2':
      throw const AuthRequiredException(
        'FanFiction.net rejected the session token',
      );
    case '8':
      throw const AuthFailedException('FanFiction.net user not found');
    case final code:
      final message = switch (jsonDecode(
        utf8.decode(body, allowMalformed: true),
      )) {
        {'Data': final String data} => data,
        _ => 'error code $code',
      };
      throw FetchException('FanFiction.net app API error: $message');
  }
}

/// Client for FanFiction.net's official Android app API.
///
/// Every call opens its own encrypted tunnel and closes it afterwards.
class FfnApiClient {
  const FfnApiClient();

  Future<FfnSession> login(String email, String password) async {
    try {
      final (headers, body) = await _post(
        '/apn/login/v3',
        fields: {
          'email': email,
          'password': password,
          'uuid': _uuid(),
          'platform': 'android',
          'needcaptcha': '0',
          'captcha': 'captchaInput',
        },
      );
      throwIfFfnError(headers, body);
      final envelope = jsonDecode(utf8.decode(body)) as Map<String, dynamic>;
      return FfnSession.fromJson(
        jsonDecode(envelope['Data'] as String) as Map<String, dynamic>,
      );
    } on FetchException catch (e) {
      throw AuthFailedException(e.message);
    }
  }

  Future<FicContent> downloadStory(
    int storyId, {
    required String sessionToken,
  }) async {
    final (headers, body) = await _post(
      '/api/story/download/v2',
      token: sessionToken,
      fields: {
        'x_json': jsonEncode({'StoryId': storyId, 'ContentHash': <int>[]}),
      },
    );
    throwIfFfnError(headers, body);
    return FfnDownload.parse(body).toFicContent();
  }

  Future<(Map<String, String>, Uint8List)> _post(
    String path, {
    required Map<String, String> fields,
    String? token,
  }) async {
    final transport = await FfnTransport.connect();
    try {
      final boundary = '----Ficfetch${_hex(randomBytes(8))}';
      final stream = transport.connection.makeRequest([
        Header.ascii(':method', 'POST'),
        Header.ascii(':scheme', 'https'),
        Header.ascii(':path', path),
        Header.ascii('content-type', 'multipart/form-data; boundary=$boundary'),
        if (token != null) Header.ascii('x-tokenv1', token),
      ]);
      stream.sendData(
        utf8.encode(_multipart(boundary, fields)),
        endStream: true,
      );

      final headers = <String, String>{};
      final body = BytesBuilder(copy: false);
      await for (final message in stream.incomingMessages.timeout(
        _requestTimeout,
      )) {
        switch (message) {
          case HeadersStreamMessage():
            for (final h in message.headers) {
              headers[utf8.decode(h.name)] = utf8.decode(h.value);
            }
          case DataStreamMessage():
            body.add(message.bytes);
        }
      }
      return (headers, body.takeBytes());
    } on TimeoutException {
      throw const FetchException('FanFiction.net app API request timed out');
    } finally {
      await transport.close();
    }
  }
}

String _multipart(String boundary, Map<String, String> fields) => [
  for (final MapEntry(:key, :value) in fields.entries)
    '--$boundary\r\nContent-Disposition: form-data; name="$key"\r\n\r\n$value\r\n',
  '--$boundary--\r\n',
].join();

String _hex(Uint8List bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

String _uuid() {
  final h = _hex(randomBytes(16));
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}
