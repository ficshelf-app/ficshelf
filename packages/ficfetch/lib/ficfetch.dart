/// FicFetch — a Dart library for scraping fanfiction metadata.
///
/// Supports **AO3** (Archive of Our Own), **FanFiction.net**,
/// **SIYE** (Sink Into Your Eyes), and **Wattpad**.
///
/// ## Usage
///
/// ```dart
/// import 'package:ficfetch/ficfetch.dart';
/// import 'package:http/http.dart' show IOClient;
///
/// void main() async {
///   final client = FicfetchClient(IOClient());
///
///   final meta = await client.fetchMetadata(
///     'https://archiveofourown.org/works/16957743',
///   );
///   print(meta.title); // "for as long as you need us"
/// }
/// ```
///
/// For web clients behind CORS, inject a custom [http.Client] that routes
/// requests through a proxy server.
library;

export 'src/epub/epub_builder.dart' show buildEpub;
export 'src/epub/epub_cover.dart' show addEpubCover;
export 'src/exceptions.dart';
export 'src/ffn/ffn_api_client.dart' show FfnApiClient, sendViaFfnTransport;
export 'src/ffn/ffn_proxy.dart'
    show ffnProxyErrorCodeHeader, isAllowedFfnProxyPath;
export 'src/ficfetch_client.dart';
export 'src/models.dart';
export 'src/normalize.dart';
export 'src/proxy_client.dart' show FicfetchProxyClient;
export 'src/scrapers/ao3.dart' show parseAo3, loginAo3;
export 'src/scrapers/ffn.dart' show parseFfn, ffnScrapeChapterLimit;
export 'src/scrapers/fichub.dart' show parseFichub, fichubServes;
export 'src/scrapers/common.dart' show plainText;
