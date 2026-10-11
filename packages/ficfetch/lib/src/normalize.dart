import 'exceptions.dart';
import 'models.dart';

const ao3Hosts = {
  'archiveofourown.org',
  'archiveofourown.com',
  'archiveofourown.net',
  'archiveofourown.gay',
  'archive.transformativeworks.org',
  'www.archive.transformativeworks.org',
  'ao3.org',
  'www.ao3.org',
};

const ffnHosts = {'fanfiction.net', 'www.fanfiction.net', 'm.fanfiction.net'};

const siyeHosts = {'siye.co.uk', 'www.siye.co.uk'};

const supportedHosts = {...ao3Hosts, ...ffnHosts, ...siyeHosts};

const allowedProxyHosts = {...supportedHosts, 'fichub.net', 'www.fichub.net'};

/// Normalizes a fanfiction URL and identifies which site it belongs to.
///
/// Returns a record with the canonical URL and the detected [Site].
/// Throws [UnsupportedUrlError] if the URL host is not recognized or
/// required identifiers are missing.
({String canonicalUrl, Site site}) normalizeUrl(String url) {
  final uri = Uri.parse(url.trim());
  var host = uri.host.toLowerCase();
  if (host.startsWith('www.')) host = host.substring(4);

  if (ao3Hosts.contains(host)) {
    final m = RegExp(r'/works/(\d+)').firstMatch(uri.path);
    if (m == null) {
      throw UnsupportedUrlError('Invalid AO3 URL: missing work id');
    }
    return (
      canonicalUrl: 'https://archiveofourown.org/works/${m.group(1)}',
      site: Site.ao3,
    );
  }

  if (ffnHosts.contains(uri.host.toLowerCase()) || ffnHosts.contains(host)) {
    final m = RegExp(r'/s/(\d+)').firstMatch(uri.path);
    if (m == null) {
      throw UnsupportedUrlError('Invalid FanFiction.net URL: missing story id');
    }
    final parts = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    final slug = parts.length > 3 ? parts[3] : '';
    return (
      canonicalUrl: 'https://www.fanfiction.net/s/${m.group(1)}/1/$slug',
      site: Site.ffn,
    );
  }

  if (siyeHosts.contains(uri.host.toLowerCase()) || siyeHosts.contains(host)) {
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
