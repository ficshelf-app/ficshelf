import 'package:test/test.dart';

import 'package:ficfetch/src/normalize.dart';
import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/exceptions.dart';

void main() {
  group('AO3', () {
    test('normalizes canonical URL', () {
      final (:canonicalUrl, :site, :id) = normalizeUrl(
        'https://archiveofourown.org/works/16957743',
      );
      expect(canonicalUrl, 'https://archiveofourown.org/works/16957743');
      expect(site, Site.ao3);
      expect(id, '16957743');
    });

    test('normalizes mirror domain .com', () {
      final (:canonicalUrl, :site, :id) = normalizeUrl(
        'https://archiveofourown.com/works/16957743',
      );
      expect(canonicalUrl, 'https://archiveofourown.org/works/16957743');
      expect(site, Site.ao3);
      expect(id, '16957743');
    });

    test('normalizes ao3.org', () {
      final (:canonicalUrl, :site, :id) = normalizeUrl(
        'https://ao3.org/works/16957743',
      );
      expect(canonicalUrl, 'https://archiveofourown.org/works/16957743');
      expect(site, Site.ao3);
      expect(id, '16957743');
    });
  });

  group('FanFiction.net', () {
    test('normalizes m. subdomain', () {
      final (:canonicalUrl, :site, :id) = normalizeUrl(
        'https://m.fanfiction.net/s/5782108/1/Harry-Potter-and-the-Methods-of-Rationality',
      );
      expect(
        canonicalUrl,
        'https://www.fanfiction.net/s/5782108/1/Harry-Potter-and-the-Methods-of-Rationality',
      );
      expect(site, Site.ffn);
      expect(id, '5782108');
    });
  });

  group('SIYE', () {
    test('normalizes www. subdomain', () {
      final (:canonicalUrl, :site, :id) = normalizeUrl(
        'https://www.siye.co.uk/viewstory.php?sid=130812',
      );
      expect(canonicalUrl, 'https://siye.co.uk/viewstory.php?sid=130812');
      expect(site, Site.siye);
      expect(id, '130812');
    });
  });

  group('Wattpad', () {
    for (final url in const [
      'https://www.wattpad.com/story/43890942-how-you-get-the-girl',
      'https://wattpad.com/story/43890942',
      'https://m.wattpad.com/story/43890942-how-you-get-the-girl/parts',
    ]) {
      test('normalizes story URL $url', () {
        final (:canonicalUrl, :site, :id) = normalizeUrl(url);
        expect(canonicalUrl, 'https://www.wattpad.com/story/43890942');
        expect(site, Site.wattpad);
        expect(id, '43890942');
      });
    }

    for (final url in const [
      'https://www.wattpad.com/144935003-how-you-get-the-girl-prologue',
      'https://www.wattpad.com/144935003-how-you-get-the-girl/page/2',
      'https://www.wattpad.com/amp/144935003',
    ]) {
      test('normalizes chapter URL $url', () {
        final (:canonicalUrl, :site, :id) = normalizeUrl(url);
        expect(canonicalUrl, 'https://www.wattpad.com/144935003');
        expect(site, Site.wattpad);
        expect(id, '144935003');
      });
    }

    test('rejects user profiles', () {
      expect(
        () => normalizeUrl('https://www.wattpad.com/user/themaraudeers'),
        throwsA(isA<UnsupportedUrlException>()),
      );
    });
  });

  group('Unsupported URLs', () {
    test('rejects unknown hosts', () {
      expect(
        () => normalizeUrl('https://example.com/story/123'),
        throwsA(isA<UnsupportedUrlException>()),
      );
    });
  });
}
