import 'exceptions.dart';
import 'models.dart';

const ao3Hosts = {
  'archiveofourown.org',
  'archiveofourown.com',
  'archiveofourown.net',
  'archiveofourown.gay',
  'archive.transformativeworks.org',
  'ao3.org',
};

const ffnHosts = {'fanfiction.net', 'm.fanfiction.net'};

const siyeHosts = {'siye.co.uk'};

const supportedHosts = {...ao3Hosts, ...ffnHosts, ...siyeHosts};

const allowedProxyHosts = {...supportedHosts, 'fichub.net'};

/// Normalizes a fanfiction URL and identifies which site it belongs to.
///
/// Returns a record with the canonical URL, the detected [Site] and the
/// site's story id.
/// Throws [UnsupportedUrlException] if the URL host is not recognized or
/// required identifiers are missing.
({String canonicalUrl, Site site, String id}) normalizeUrl(String url) {
  final uri = Uri.parse(url.trim());
  var host = uri.host.toLowerCase();
  if (host.startsWith('www.')) host = host.substring(4);

  if (ao3Hosts.contains(host)) {
    final id = RegExp(r'/works/(\d+)').firstMatch(uri.path)?.group(1);
    if (id == null) {
      throw UnsupportedUrlException('Invalid AO3 URL: missing work id');
    }
    return (
      canonicalUrl: 'https://archiveofourown.org/works/$id',
      site: Site.ao3,
      id: id,
    );
  }

  if (ffnHosts.contains(host)) {
    final id = RegExp(r'/s/(\d+)').firstMatch(uri.path)?.group(1);
    if (id == null) {
      throw UnsupportedUrlException(
        'Invalid FanFiction.net URL: missing story id',
      );
    }
    final parts = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    final slug = parts.length > 3 ? parts[3] : '';
    return (
      canonicalUrl: 'https://www.fanfiction.net/s/$id/1/$slug',
      site: Site.ffn,
      id: id,
    );
  }

  if (siyeHosts.contains(host)) {
    final id = uri.queryParameters['sid'];
    if (id == null || id.isEmpty) {
      throw UnsupportedUrlException('Invalid SIYE URL: missing sid');
    }
    return (
      canonicalUrl: 'https://siye.co.uk/viewstory.php?sid=$id',
      site: Site.siye,
      id: id,
    );
  }

  throw UnsupportedUrlException('Unsupported URL host: $host');
}
