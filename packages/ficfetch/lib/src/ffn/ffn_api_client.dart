import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' show Client;
import 'package:http2/transport.dart';

import '../exceptions.dart';
import '../models.dart';
import 'ffn_crypto.dart';
import 'ffn_models.dart';
import 'ffn_proxy.dart';
import 'ffn_transport.dart';

const _requestTimeout = Duration(seconds: 30);

/// Maps failures (HTTP 200 even on error) to exceptions.
///
/// `x-error-code` 2 and 8 are auth failures. Any other code is only an error
/// if the body is a JSON envelope with a non-zero `Code`: a successful login
/// is returned with `x-error-code: 1` and `{"Code": 0, ...}`.
void throwIfFfnError(Map<String, String> headers, Uint8List body) {
  switch (headers['x-error-code']) {
    case '2':
      throw const AuthRequiredException(
        'FanFiction.net rejected the session token',
      );
    case '8':
      throw const AuthFailedException('FanFiction.net user not found');
  }
  if (_envelope(body) case {
    'Code': final int code,
    'Data': final data,
  } when code != 0) {
    throw FetchException('FanFiction.net app API error: $data');
  }
}

Map<String, dynamic>? _envelope(Uint8List body) {
  try {
    return jsonDecode(utf8.decode(body)) as Map<String, dynamic>;
  } on Object {
    return null;
  }
}

/// Carries one app API request and returns the response headers and body.
typedef FfnSend =
    Future<(Map<String, String>, Uint8List)> Function(
      String path, {
      Map<String, String>? fields,
      String? token,
    });

/// Client for FanFiction.net's official Android app API.
///
/// By default every call opens its own encrypted tunnel and closes it
/// afterwards; pass [send] to carry requests some other way.
class FfnApiClient {
  const FfnApiClient({FfnSend send = sendViaFfnTransport}) : _send = send;

  /// Relays every call through the proxy at [proxyBase], for clients that
  /// cannot open raw TCP sockets, such as web.
  FfnApiClient.viaProxy(Client inner, {required String proxyBase})
    : _send = sendViaFfnProxy(inner, proxyBase);

  final FfnSend _send;

  /// Returns the session token to pass as `sessionToken` on later calls.
  Future<String> login(String email, String password) async {
    final (headers, body) = await _send(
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
    final envelope = _envelope(body);
    if (envelope case {
      'Code': final int code,
      'Data': final data,
    } when code != 0) {
      throw AuthFailedException('Login failed: $data');
    }
    throwIfFfnError(headers, body);
    return _parsed(() {
      final session =
          jsonDecode(envelope!['Data'] as String) as Map<String, dynamic>;
      return session['TokenId'] as String;
    });
  }

  /// [canonicalUrl] is `https://www.fanfiction.net/s/<id>/...`.
  Future<FicMetadata> fetchMetadata(
    String canonicalUrl, {
    required String sessionToken,
  }) async {
    final (headers, body) = await _send(
      '/api/story/info?id=${_storyId(canonicalUrl)}',
      token: sessionToken,
    );
    throwIfFfnError(headers, body);
    return _parsed(
      () => ffnStoryToMetadata(
        jsonDecode(utf8.decode(body)) as Map<String, dynamic>,
        source: canonicalUrl,
      ),
    );
  }

  Future<FicContent> downloadStory(
    String canonicalUrl, {
    required String sessionToken,
  }) async {
    final (headers, body) = await _send(
      '/api/story/download/v2',
      token: sessionToken,
      fields: {
        'x_json': jsonEncode({
          'StoryId': _storyId(canonicalUrl),
          'ContentHash': <int>[],
        }),
      },
    );
    throwIfFfnError(headers, body);
    return parseFfnDownload(body, source: canonicalUrl);
  }
}

/// POSTs [fields] as multipart form data, or GETs when there are none.
Future<(Map<String, String>, Uint8List)> sendViaFfnTransport(
  String path, {
  Map<String, String>? fields,
  String? token,
}) async {
  final transport = await FfnTransport.connect();
  try {
    final boundary = '----Ficfetch${_hex(randomBytes(8))}';
    final stream = transport.connection.makeRequest([
      Header.ascii(':method', fields == null ? 'GET' : 'POST'),
      Header.ascii(':scheme', 'https'),
      Header.ascii(':path', path),
      if (fields != null)
        Header.ascii('content-type', 'multipart/form-data; boundary=$boundary'),
      if (token != null) Header.ascii('x-tokenv1', token),
    ], endStream: fields == null);
    if (fields != null) {
      stream.sendData(
        utf8.encode(_multipart(boundary, fields)),
        endStream: true,
      );
    }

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
  } on Object catch (e) {
    throw FetchException('FanFiction.net app API request failed: $e');
  } finally {
    await transport.close();
  }
}

int _storyId(String canonicalUrl) =>
    int.parse(Uri.parse(canonicalUrl).pathSegments[1]);

T _parsed<T>(T Function() parse) {
  try {
    return parse();
  } on FicfetchException {
    rethrow;
  } on Object catch (e) {
    throw ParseException('Unexpected FanFiction.net app response: $e');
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
