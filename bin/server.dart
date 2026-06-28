import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:curl_impersonate_dart/curl_impersonate_dart.dart';

void main(List<String> args) {
  final port = int.tryParse(args.elementAtOrNull(0) ?? '') ?? 8080;
  final host = args.elementAtOrNull(1) ?? '0.0.0.0';
  _run(host, port);
}

/// Domains the proxy will forward requests to.
const _allowedHosts = {
  // AO3
  'archiveofourown.org', 'archiveofourown.com', 'archiveofourown.net',
  'archiveofourown.gay', 'archive.transformativeworks.org', 'ao3.org',
  // FanFiction.net
  'fanfiction.net', 'www.fanfiction.net', 'm.fanfiction.net',
  // SIYE
  'siye.co.uk', 'www.siye.co.uk',
};

Future<void> _run(String host, int port) async {
  final client = CurlImpersonateClient(
    defaultImpersonate: BrowserProfile.chromeAndroid,
  );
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

  final target = Uri.parse(rawUrl);
  final host = target.host.toLowerCase();

  if (!_allowedHosts.contains(host)) {
    _json(req, 400, {'error': 'Unsupported host: $host'});
    return;
  }

  if (target.scheme != 'https' && target.scheme != 'http') {
    _json(req, 400, {'error': 'Only http/https URLs are supported'});
    return;
  }

  // Forward relevant headers so the target sees browser-impersonation headers
  // set by the library's fetch functions.
  final headers = <String, String>{};
  for (final name in [
    'accept', 'accept-language', 'referer', 'origin', 'cookie',
    'user-agent',
  ]) {
    final value = req.headers.value(name);
    if (value != null) headers[name] = value;
  }

  try {
    final upstream = await client.get(target, headers: headers);
    final res = req.response;
    res.statusCode = upstream.statusCode;
    res.headers.contentType = ContentType.html;
    _cors(req);
    res.write(upstream.body);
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
  final allowed = host == 'localhost' ||
      host == '127.0.0.1' ||
      host == 'ficshelf.app' ||
      host.endsWith('.ficshelf.app');

  if (!allowed) return;

  final res = req.response;
  res.headers
    ..set('access-control-allow-origin', origin)
    ..set('access-control-allow-methods', 'GET, OPTIONS')
    ..set('access-control-allow-headers', 'Accept, Accept-Language, Referer, Origin, Cookie, X-AO3-Session')
    ..set('access-control-max-age', '86400');
}
