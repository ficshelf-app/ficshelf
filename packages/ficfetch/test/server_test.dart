import 'package:ficfetch/ficfetch.dart';
import 'package:test/test.dart';

void main() {
  final proxyHosts = allowedProxyHosts;
  final normalizeHosts = supportedHosts;

  group('proxy allowlist', () {
    test('covers every host normalizeUrl can accept', () {
      // The bug this guards: a host was added to the scrapers, the client
      // started routing it through the proxy, and the proxy rejected it with
      // HTTP 400 — which is indistinguishable from "the source had no data".
      final missing = normalizeHosts.difference(proxyHosts);
      expect(
        missing,
        isEmpty,
        reason:
            'bin/server.dart would reject these hosts with HTTP 400, so any '
            'client reaching them via FicfetchProxyClient fails instantly. '
            'Add them to _allowedHosts.',
      );
    });

    test('allows fichub.net, which is only ever reached via the proxy', () {
      // fichub.net sends no CORS headers, so on web the proxy is the sole
      // transport. Excluding it silently disables the FicHub contestant.
      expect(proxyHosts, containsAll(['fichub.net', 'www.fichub.net']));
    });

    test('does not allow arbitrary hosts', () {
      // The allowlist is the only thing keeping this from being an open
      // proxy; widening it for one API must not have become a wildcard.
      expect(proxyHosts, isNot(contains('example.com')));
      expect(proxyHosts, everyElement(contains('.')));
    });
  });
}
