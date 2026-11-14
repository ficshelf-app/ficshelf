/// FicFetch — a Dart library for scraping fanfiction metadata.
///
/// Supports **AO3** (Archive of Our Own), **FanFiction.net**, and
/// **SIYE** (Sink Into Your Eyes).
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
export 'src/ffn/ffn_api_client.dart' show FfnApiClient;
export 'src/ffn/ffn_models.dart' show FfnSession;
export 'src/ficfetch_client.dart';
export 'src/models.dart';
export 'src/normalize.dart';
export 'src/scrapers/ao3.dart'
    show
        parseAo3,
        fetchAo3,
        parseAo3Content,
        fetchAo3Content,
        validateSessionToken,
        extractAo3CsrfToken,
        loginAo3;

export 'src/scrapers/common.dart';
export 'src/scrapers/ffn.dart'
    show
        parseFfn,
        fetchFfn,
        fetchFfnPage,
        parseFfnChapter,
        fetchFfnContentFrom,
        ffnChapterUrl,
        ffnGenres,
        ffnScrapeChapterLimit,
        ffnDesktopUserAgent;
export 'src/scrapers/fichub.dart'
    show
        parseFichub,
        fetchFichub,
        parseFichubEpub,
        fetchFichubEpub,
        fichubKnownSites,
        fichubMetaEndpoint,
        fichubEpubEndpoint,
        defaultFichubUserAgent;
export 'src/scrapers/siye.dart'
    show parseSiye, fetchSiye, parseSiyeChapters, fetchSiyeContent;
export 'src/proxy_client.dart' show FicfetchProxyClient;
