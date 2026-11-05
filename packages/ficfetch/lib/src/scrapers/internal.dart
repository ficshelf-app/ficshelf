import 'package:http/http.dart';

import '../exceptions.dart';
import 'common.dart';

const htmlAccept =
    'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8';

const navigationHeaders = <String, String>{
  'Sec-Fetch-Dest': 'document',
  'Sec-Fetch-Mode': 'navigate',
  'Sec-Fetch-Site': 'none',
  'Sec-Fetch-User': '?1',
};

bool neverCancelled() => false;

extension NullIfEmpty on String? {
  String? get nullIfEmpty => this?.isNotEmpty == true ? this : null;
}

/// GETs [uri] with retry and throws `FetchError('<what> returned status N')`
/// on any non-200 response.
Future<Response> getOrThrow(
  Client client,
  Uri uri,
  String what, {
  Map<String, String>? headers,
  Duration timeout = defaultRequestTimeout,
}) async {
  final response = await retryWithBackoff(
    () => client.get(uri, headers: headers),
    timeout: timeout,
  );
  if (response.statusCode != 200) {
    throw FetchError('$what returned status ${response.statusCode}');
  }
  return response;
}
