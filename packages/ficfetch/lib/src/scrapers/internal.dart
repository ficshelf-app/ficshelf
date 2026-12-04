import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart';

import '../exceptions.dart';
import '../models.dart';
import 'common.dart';

const _blockTags = {'p', 'div', 'blockquote', 'ul', 'ol', 'li'};

final _whitespaceRun = RegExp(r'\s+');
final _spacesAroundNewline = RegExp(r' *\n *');
final _blankLineRun = RegExp(r'\n{3,}');

/// Plain text of [node] with markup dropped and line breaks kept: `<br>`
/// becomes a newline and block elements become paragraphs.
String? htmlToText(Node? node) {
  if (node == null) return null;
  final out = StringBuffer();
  void walk(Node n) {
    switch (n) {
      case Text(:final data):
        out.write(data.replaceAll(_whitespaceRun, ' '));
      case Element(localName: 'br'):
        out.write('\n');
      case Element(:final localName) when _blockTags.contains(localName):
        out.write('\n\n');
        n.nodes.forEach(walk);
        out.write('\n\n');
      default:
        n.nodes.forEach(walk);
    }
  }

  walk(node);
  return out
      .toString()
      .replaceAll(_spacesAroundNewline, '\n')
      .replaceAll(_blankLineRun, '\n\n')
      .trim();
}

/// Plain text of [text], which may hold HTML: markup is dropped, entities
/// are decoded, and its own line breaks are kept.
String plainText(String text) =>
    htmlToText(html_parser.parseFragment(text.replaceAll('\n', '<br>')))!;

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

/// GETs [uri] with retry and throws a [FetchException] naming who refused on any
/// non-200 response: [site], or FicHub when there is none.
Future<Response> getOrThrow(
  Client client,
  Uri uri, {
  Site? site,
  Map<String, String>? headers,
  Duration timeout = defaultRequestTimeout,
}) async {
  final response = await retryWithBackoff(
    () => client.get(uri, headers: headers),
    timeout: timeout,
  );
  final status = response.statusCode;
  if (status == 200) return response;

  final who = switch (site) {
    Site.ao3 => 'AO3',
    Site.ffn => 'FanFiction.net',
    Site.siye => 'SIYE',
    null => 'FicHub',
  };
  throw FetchException(
    looksLikeChallenge(decodeBody(response))
        ? '$who blocked the request with an anti-bot challenge '
              '(HTTP $status). Retry, or use a client that impersonates a '
              'browser TLS fingerprint.'
        : isRateLimited(response)
        ? '$who rate limited the request (HTTP 429). Retry later.'
        : '$who returned status $status',
    statusCode: status,
    site: site,
    fichub: site == null,
  );
}
