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
  final client = FicfetchClient(CurlImpersonateClient(defaultImpersonate: BrowserProfile.chromeAndroid));
  final server = await HttpServer.bind(host, port);
  stderr.writeln('ficfetch proxy listening on http://$host:$port');

  await for (final req in server) {
    if (req.method == 'OPTIONS') {
      _cors(req);
      req.response.close();
    } else if (req.method == 'GET' && req.uri.path == '/metadata') {
      await _metadata(req, client);
    } else {
      _json(req, 404, {'error': 'Not found'});
    }
  }
}

Future<void> _metadata(HttpRequest req, FicfetchClient client) async {
  final url = req.uri.queryParameters['url'];
  if (url == null || url.isEmpty) {
    _json(req, 400, {'error': 'Missing "url" query parameter'});
    return;
  }

  final session = req.headers.value('x-ao3-session');

  try {
    final meta = await client.fetchMetadata(url, ao3SessionToken: session);
    _json(req, 200, meta.toJson(), cache: true);
  } on UnsupportedUrlError catch (e) {
    _json(req, 400, {'error': e.message});
  } on AuthRequiredError catch (e) {
    _json(req, 401, {'error': e.message});
  } on StoryNotFoundError catch (e) {
    _json(req, 404, {'error': e.message});
  } on ParseError catch (e) {
    _json(req, 422, {'error': e.message});
  } on FetchError catch (e) {
    _json(req, 503, {'error': e.message});
  } catch (e) {
    stderr.writeln('Unexpected error: $e');
    _json(req, 503, {'error': 'Unexpected error'});
  }
}

void _json(HttpRequest req, int status, Object body, {bool cache = false}) {
  final res = req.response;
  res.statusCode = status;
  res.headers.contentType = ContentType.json;
  _cors(req);
  if (cache) {
    res.headers.set('cache-control', 'public, max-age=300');
  }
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
    ..set('access-control-allow-headers', 'X-AO3-Session')
    ..set('access-control-max-age', '86400');
}
