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

  group('Unsupported URLs', () {
    test('rejects unknown hosts', () {
      expect(
        () => normalizeUrl('https://example.com/story/123'),
        throwsA(isA<UnsupportedUrlException>()),
      );
    });
  });
}
