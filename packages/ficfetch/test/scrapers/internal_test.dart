import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/internal.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  group('htmlToText', () {
    String? text(String html) => htmlToText(html_parser.parseFragment(html));

    test('turns <br> into newlines and drops styling', () {
      expect(
        text('Line one.<br><br><i>Line</i> <b>two</b>.<br />Line three.'),
        'Line one.\n\nLine two.\nLine three.',
      );
    });

    test(
      'separates paragraphs with a blank line and ignores source layout',
      () {
        expect(
          text('\n   <p>First\n   half.</p>\n   <p>Second.</p>\n'),
          'First half.\n\nSecond.',
        );
      },
    );

    test('is null for a missing node', () {
      expect(htmlToText(null), isNull);
    });
  });

  group('getOrThrow', () {
    Future<http.Response> get(int status, {String body = '', Site? site}) =>
        getOrThrow(
          MockClient((_) async => http.Response(body, status)),
          Uri.parse('https://example.org'),
          site: site,
        );

    test('reports the status code and which site refused', () {
      expect(
        get(418, site: Site.ao3),
        throwsA(
          isA<FetchException>()
              .having((e) => e.statusCode, 'statusCode', 418)
              .having((e) => e.site, 'site', Site.ao3)
              .having((e) => e.fichub, 'fichub', isFalse)
              .having((e) => e.message, 'message', 'AO3 returned status 418'),
        ),
      );
    });

    test('blames FicHub without a site', () {
      expect(
        get(500),
        throwsA(
          isA<FetchException>()
              .having((e) => e.site, 'site', isNull)
              .having((e) => e.fichub, 'fichub', isTrue),
        ),
      );
    });

    test('names an anti-bot challenge', () {
      expect(
        get(403, body: 'Just a moment...', site: Site.ffn),
        throwsA(
          isA<FetchException>().having(
            (e) => e.message,
            'message',
            startsWith(
              'FanFiction.net blocked the request with an anti-bot challenge',
            ),
          ),
        ),
      );
    });
  });
}
