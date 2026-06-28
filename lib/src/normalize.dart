import 'exceptions.dart';
import 'models.dart';

const _ao3Hosts = {
  'archiveofourown.org',
  'archiveofourown.com',
  'archiveofourown.net',
  'archiveofourown.gay',
  'archive.transformativeworks.org',
  'www.archive.transformativeworks.org',
  'ao3.org',
  'www.ao3.org',
};

/// Normalizes a fanfiction URL and identifies which site it belongs to.
///
/// Returns a record with the canonical URL and the detected [Site].
/// Throws [UnsupportedUrlError] if the URL host is not recognized or
/// required identifiers are missing.
({String canonicalUrl, Site site}) normalizeUrl(String url) {
  final uri = Uri.parse(url.trim());
  var host = uri.host.toLowerCase();
  if (host.startsWith('www.')) host = host.substring(4);

  // AO3
  if (_ao3Hosts.contains(host)) {
    final m = RegExp(r'/works/(\d+)').firstMatch(uri.path);
    if (m == null) {
      throw UnsupportedUrlError('Invalid AO3 URL: missing work id');
    }
    return (
      canonicalUrl: 'https://archiveofourown.gay/works/${m.group(1)}',
      site: Site.ao3,
    );
  }

  // FanFiction.net
  if (host == 'fanfiction.net' ||
      host == 'www.fanfiction.net' ||
      host == 'm.fanfiction.net') {
    final m = RegExp(r'/s/(\d+)').firstMatch(uri.path);
    if (m == null) {
      throw UnsupportedUrlError(
        'Invalid FanFiction.net URL: missing story id',
      );
    }
    final parts = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    final slug = parts.length > 3 ? parts[3] : '';
    return (
      canonicalUrl:
          'https://www.fanfiction.net/s/${m.group(1)}/1/$slug',
      site: Site.fanfictionNet,
    );
  }

  // SIYE
  if (host == 'siye.co.uk' || host == 'www.siye.co.uk') {
    final sid = uri.queryParameters['sid'];
    if (sid == null || sid.isEmpty) {
      throw UnsupportedUrlError('Invalid SIYE URL: missing sid');
    }
    return (
      canonicalUrl: 'https://siye.co.uk/viewstory.php?sid=$sid',
      site: Site.siye,
    );
  }

  throw UnsupportedUrlError('Unsupported URL host: $host');
}
