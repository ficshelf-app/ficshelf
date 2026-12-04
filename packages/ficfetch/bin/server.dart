import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:curl_impersonate_dart/curl_impersonate_dart.dart';
import 'package:ficfetch/ficfetch.dart';

void main(List<String> args) {
  final port = int.tryParse(args.elementAtOrNull(0) ?? '') ?? 8080;
  final host = args.elementAtOrNull(1) ?? '0.0.0.0';
  _run(host, port);
}

Future<void> _run(String host, int port) async {
  final client = CurlImpersonateClient(
    defaultImpersonate: BrowserProfile.chromeAndroid,
  );
  // This proxy exists specifically to supply a browser TLS fingerprint to
  // browser clients that cannot set one themselves. On desktop the native
  // library is unavailable and the client degrades to plain package:http, so
  // the proxy would silently provide no fingerprint at all. Warn loudly.
  if (!client.isNative) {
    stderr.writeln(
      'WARNING: TLS impersonation is inactive on '
      '${Platform.operatingSystem} (native libcurl-impersonate unavailable). '
      'This proxy will serve dart:io fingerprints, not browser ones. Deploy '
      'to iOS/Android for real impersonation.',
    );
  }
  final server = await HttpServer.bind(host, port);
  stderr.writeln('ficfetch proxy listening on http://$host:$port');

  await for (final req in server) {
    if (req.method == 'OPTIONS') {
      _cors(req);
      req.response.close();
    } else if (req.method == 'GET' && req.uri.path == '/fetch') {
      await _fetch(req, client);
    } else if (req.method == 'POST' && req.uri.path == '/ao3/login') {
      await _ao3Login(req, client);
    } else if (req.method == 'POST' && req.uri.path == '/ffn/api') {
      await _ffnApi(req);
    } else {
      _json(req, 404, {'error': 'Not found'});
    }
  }
}

Future<void> _fetch(HttpRequest req, CurlImpersonateClient client) async {
  final rawUrl = req.uri.queryParameters['url'];
  if (rawUrl == null || rawUrl.isEmpty) {
    _json(req, 400, {'error': 'Missing "url" query parameter'});
    return;
  }

  // Validate hostname only — any path on a supported host is allowed
  // (story pages, author pages, search, anything the user needs).
  final target = Uri.parse(rawUrl);
  var host = target.host.toLowerCase();
  if (host.startsWith('www.')) host = host.substring(4);
  if (!allowedProxyHosts.contains(host)) {
    _json(req, 400, {'error': 'Unsupported URL host: ${target.host}'});
    return;
  }

  // Build browser-impersonation headers server-side.
  // Browsers strip Origin, Referer, Cookie, and User-Agent from
  // JavaScript-initiated requests (forbidden headers), so the proxy
  // must reconstruct them based on the target domain.
  final origin = '${target.scheme}://${target.host}';
  final headers = <String, String>{
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.9',
    'Origin': origin,
    'Referer': '$origin/',
    // User-Agent is normally supplied by CurlImpersonateClient's
    // impersonation profile, and deliberately not set here: overriding it
    // would desync the User-Agent from the TLS fingerprint. Note that on
    // desktop the client is not impersonating at all (see the isNative
    // warning in _run), and these requests go out as plain dart:io.
  };

  // Reconstruct cookies that the client repackaged as X- headers
  // (browsers strip the Cookie header from JS-initiated requests).
  final cookies = <String>[];
  final session = req.headers.value('x-ao3-session');
  if (session != null) cookies.add('_otwarchive_session=$session');
  final tos = req.headers.value('x-ao3-accepted-tos');
  if (tos != null) cookies.add('accepted_tos=$tos');
  if (cookies.isNotEmpty) headers['Cookie'] = cookies.join('; ');

  try {
    final upstream = await client.get(target, headers: headers);
    final res = req.response;
    res.statusCode = upstream.statusCode;
    final contentType = upstream.headers['content-type'];
    if (contentType != null) {
      res.headers.set(HttpHeaders.contentTypeHeader, contentType);
    } else {
      res.headers.contentType = ContentType.binary;
    }
    _cors(req);
    res.add(upstream.bodyBytes);
    unawaited(res.close());
  } on Exception catch (e) {
    _json(req, 502, {'error': 'Upstream fetch failed: $e'});
  }
}

Future<void> _ao3Login(HttpRequest req, CurlImpersonateClient client) async {
  try {
    final content = await utf8.decoder.bind(req).join();
    final body = jsonDecode(content) as Map<String, dynamic>;
    final username = body['username'] as String?;
    final password = body['password'] as String?;
    final rememberMe = body['remember_me'] as bool? ?? true;

    if (username == null ||
        username.isEmpty ||
        password == null ||
        password.isEmpty) {
      _json(req, 400, {'error': 'Missing "username" or "password"'});
      return;
    }

    final session = await loginAo3(
      client,
      username: username,
      password: password,
      rememberMe: rememberMe,
    );

    _json(req, 200, session.toJson());
  } on AuthFailedException catch (e) {
    _json(req, 401, {'error': e.message});
  } on Exception catch (e) {
    _json(req, 502, {'error': 'Upstream AO3 login failed: $e'});
  }
}

Future<void> _ffnApi(HttpRequest req) async {
  final String path;
  final Map<String, String>? fields;
  final String? token;
  try {
    final body =
        jsonDecode(await utf8.decoder.bind(req).join()) as Map<String, dynamic>;
    path = body['path'] as String;
    fields = (body['fields'] as Map<String, dynamic>?)?.cast<String, String>();
    token = body['token'] as String?;
  } on Object {
    _json(req, 400, {'error': 'Malformed FFN app API request'});
    return;
  }
  if (!isAllowedFfnProxyPath(path)) {
    _json(req, 400, {'error': 'Unsupported FFN app API path: $path'});
    return;
  }

  try {
    final (headers, bytes) = await sendViaFfnTransport(
      path,
      fields: fields,
      token: token,
    );
    final res = req.response
      ..statusCode = 200
      ..headers.contentType = ContentType.binary;
    final errorCode = headers[ffnProxyErrorCodeHeader];
    if (errorCode != null) res.headers.set(ffnProxyErrorCodeHeader, errorCode);
    _cors(req);
    res.add(bytes);
    unawaited(res.close());
  } on FicfetchException catch (e) {
    _json(req, 502, {'error': e.message});
  }
}

void _json(HttpRequest req, int status, Object body) {
  final res = req.response;
  res.statusCode = status;
  res.headers.contentType = ContentType.json;
  _cors(req);
  res.write(jsonEncode(body));
  res.close();
}

void _cors(HttpRequest req) {
  final origin = req.headers.value('origin');
  if (origin == null) return;

  final uri = Uri.tryParse(origin);
  if (uri == null) return;

  final host = uri.host;
  final allowed =
      host == 'localhost' ||
      host == '127.0.0.1' ||
      host == 'ficshelf.app' ||
      host.endsWith('.ficshelf.app');

  if (!allowed) return;

  final res = req.response;
  res.headers
    ..set('access-control-allow-origin', origin)
    ..set('access-control-allow-methods', 'GET, POST, OPTIONS')
    ..set(
      'access-control-allow-headers',
      'Content-Type, Accept, X-AO3-Session, X-AO3-Accepted-TOS',
    )
    ..set('access-control-expose-headers', ffnProxyErrorCodeHeader)
    ..set('access-control-max-age', '86400');
}
