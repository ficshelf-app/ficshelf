import 'package:ficfetch/src/exceptions.dart';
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

  test('getOrThrow reports the status code and who refused', () {
    final client = MockClient((_) async => http.Response('', 418));

    expect(
      () => getOrThrow(client, Uri.parse('https://example.org'), 'AO3'),
      throwsA(
        isA<FetchError>()
            .having((e) => e.statusCode, 'statusCode', 418)
            .having((e) => e.site, 'site', 'AO3'),
      ),
    );
  });
}
