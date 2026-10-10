import 'dart:io';

import 'package:test/test.dart';

import 'test_helper.dart';

/// Extracts the string literals from a `const <name> = { ... };` block.
///
/// The proxy allowlist is private to `bin/server.dart` and cannot be imported,
/// so it is read as source. That is acceptable for a drift test: the thing
/// being guarded is precisely that two hand-maintained lists agree.
Set<String> _hostSetFrom(String path, String name) {
  final source = fixtureFile(path).readAsStringSync();
  final start = source.indexOf('$name = {');
  if (start == -1) {
    throw StateError('$name not found in $path');
  }

  final open = source.indexOf('{', start);
  final close = source.indexOf('};', open);
  // Strip line comments before extracting: an apostrophe inside prose ("FicHub's
  // …") would otherwise pair with the next quoted string and swallow it.
  final body = source
      .substring(open + 1, close)
      .split('\n')
      .map((line) => line.contains('//') ? line.split('//').first : line)
      .join('\n');

  return RegExp(r"'([^']+)'").allMatches(body).map((m) => m.group(1)!).toSet();
}

void main() {
  final proxyHosts = _hostSetFrom('bin/server.dart', '_allowedHosts');
  final normalizeHosts = _hostSetFrom('lib/src/normalize.dart', '_ao3Hosts');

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
