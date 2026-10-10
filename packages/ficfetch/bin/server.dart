import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:curl_impersonate_dart/curl_impersonate_dart.dart';

const _allowedHosts = {
  'archiveofourown.org',
  'archiveofourown.com',
  'archiveofourown.net',
  'archiveofourown.gay',
  'archive.transformativeworks.org',
  'www.archive.transformativeworks.org',
  'ao3.org',
  'www.ao3.org',
  'fanfiction.net',
  'www.fanfiction.net',
  'm.fanfiction.net',
  'siye.co.uk',
  'www.siye.co.uk',
  // FicHub's metadata API. Reached only via this proxy: fichub.net serves no
  // CORS headers at all, so a browser cannot call it directly. Without this
  // entry the FicHub contestant fails instantly with HTTP 400 on web, which
  // looks exactly like "FicHub has no data" — it is the proxy rejecting the
  // host, not an empty response. See the drift test in test/server_test.dart.
  'fichub.net',
  'www.fichub.net',
};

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
  if (!_allowedHosts.contains(host)) {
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
    res.headers.contentType = ContentType.html;
    _cors(req);
    res.add(upstream.bodyBytes);
    unawaited(res.close());
  } on Exception catch (e) {
    _json(req, 502, {'error': 'Upstream fetch failed: $e'});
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
    ..set('access-control-allow-methods', 'GET, OPTIONS')
    ..set('access-control-allow-headers', 'X-AO3-Session, X-AO3-Accepted-TOS')
    ..set('access-control-max-age', '86400');
}
