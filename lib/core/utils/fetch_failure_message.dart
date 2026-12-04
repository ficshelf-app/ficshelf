import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/model/site_label.dart';

String fetchFailureMessage(FetchException error, {bool manualEntry = true}) {
  final site = error.fichub ? 'FicHub' : error.site?.label ?? 'The site';
  final byHand = manualEntry ? ', or fill the details in by hand' : '';
  if (error.declined) {
    return "$site won't serve this fic. Authors can opt out of it, and it currently doesn't "
        'serve AO3 works. Use the original site$byHand.';
  }
  return switch ((error.site, error.statusCode)) {
    (_, null) =>
      "Couldn't fetch details. Check your connection${manualEntry ? ', or fill them in by hand' : ' and try again'}.",
    (Site.ao3, 418) =>
      'AO3 is down or blocking requests (418). Your link is fine. Check otwstatus.org for '
          "AO3's status$byHand.",
    (_, 429) => '$site is rate limiting requests (429). Wait a few minutes, then try again.',
    (_, final int code) when const {403, 418, 503}.contains(code) || code >= 520 =>
      '$site is refusing requests ($code). This usually means maintenance or '
          'bot protection, not a bad link. Try again later$byHand.',
    (_, final code?) => '$site returned an error ($code). Try again later$byHand.',
  };
}
