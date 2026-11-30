import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart';

import '../exceptions.dart';
import 'ffn_api_client.dart';

const ffnProxyErrorCodeHeader = 'x-error-code';

/// The only app API paths the proxy will relay.
const allowedFfnProxyPaths = {
  '/apn/login/v3',
  '/api/story/info',
  '/api/story/download/v2',
};

bool isAllowedFfnProxyPath(String path) =>
    allowedFfnProxyPaths.contains(path.split('?').first);

/// Relays app API requests through the proxy's `POST /ffn/api` endpoint.
FfnSend sendViaFfnProxy(Client inner, String proxyBase) {
  final endpoint = Uri.parse(
    '${proxyBase.endsWith('/') ? proxyBase.substring(0, proxyBase.length - 1) : proxyBase}/ffn/api',
  );
  return (path, {fields, token}) async {
    final Response response;
    try {
      response = await inner.post(
        endpoint,
        headers: {'content-type': 'application/json'},
        body: jsonEncode({'path': path, 'fields': ?fields, 'token': ?token}),
      );
    } on Object catch (e) {
      throw FetchException('FanFiction.net app API proxy request failed: $e');
    }
    if (response.statusCode != 200) {
      throw FetchException(
        'FanFiction.net app API proxy failed with status '
        '${response.statusCode}',
      );
    }
    final code = response.headers[ffnProxyErrorCodeHeader];
    return (
      {ffnProxyErrorCodeHeader: ?code},
      Uint8List.fromList(response.bodyBytes),
    );
  };
}
