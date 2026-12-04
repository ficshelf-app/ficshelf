import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/utils/fetch_failure_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('names who refused and the status for blocks and maintenance', () {
    final message = fetchFailureMessage(
      const FetchException('AO3 returned status 503', statusCode: 503, site: Site.ao3),
    );

    expect(message, startsWith('AO3 is refusing requests (503).'));
    expect(message, contains('not a bad link'));
  });

  test('says the link is fine when AO3 itself is down', () {
    final message = fetchFailureMessage(
      const FetchException('AO3 returned status 418', statusCode: 418, site: Site.ao3),
    );

    expect(message, startsWith('AO3 is down or blocking requests (418).'));
    expect(message, contains('otwstatus.org'));
  });

  test('explains when FicHub declines a fic', () {
    final message = fetchFailureMessage(
      const FetchException(
        'FicHub could not produce this fic (err -7, ret 5)',
        fichub: true,
        declined: true,
      ),
    );

    expect(message, startsWith("FicHub won't serve this fic."));
  });

  test('keeps the generic refusal text for other sites at 418', () {
    final message = fetchFailureMessage(
      const FetchException('FicHub returned status 418', statusCode: 418, fichub: true),
    );

    expect(message, startsWith('FicHub is refusing requests (418).'));
  });

  test('tells the user to wait when rate limited', () {
    final message = fetchFailureMessage(
      const FetchException('FicHub returned status 429', statusCode: 429, fichub: true),
    );

    expect(message, startsWith('FicHub is rate limiting requests (429).'));
  });

  test('falls back to a connection hint without a status', () {
    final message = fetchFailureMessage(const FetchException('Request timed out after 20s'));

    expect(message, startsWith("Couldn't fetch details."));
  });

  test('drops the fill-in-by-hand advice when manual entry is not an option', () {
    const errors = [
      FetchException('timed out'),
      FetchException('blocked', statusCode: 503, site: Site.ao3),
      FetchException('teapot', statusCode: 418, site: Site.ao3),
      FetchException('odd', statusCode: 404, fichub: true),
      FetchException('declined', fichub: true, declined: true),
    ];

    for (final error in errors) {
      expect(fetchFailureMessage(error), contains('by hand'));
      expect(fetchFailureMessage(error, manualEntry: false), isNot(contains('by hand')));
    }
  });
}
