import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/features/edit/fetch_failure_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('names who refused and the status for blocks and maintenance', () {
    final message = fetchFailureMessage(
      const FetchError('AO3 returned status 418', statusCode: 418, site: 'AO3'),
    );

    expect(message, startsWith('AO3 is refusing requests (418).'));
    expect(message, contains('not a bad link'));
  });

  test('tells the user to wait when rate limited', () {
    final message = fetchFailureMessage(
      const FetchError('FicHub returned status 429', statusCode: 429, site: 'FicHub'),
    );

    expect(message, startsWith('FicHub is rate limiting requests (429).'));
  });

  test('falls back to a connection hint without a status', () {
    final message = fetchFailureMessage(const FetchError('Request timed out after 20s'));

    expect(message, startsWith("Couldn't fetch details."));
  });
}
