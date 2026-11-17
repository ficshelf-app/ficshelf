import 'package:ficfetch/ficfetch.dart';

String fetchFailureMessage(FetchError error) {
  final site = error.site ?? 'The site';
  if (error.declined) {
    return "$site won't serve this fic. Authors can opt out of it, and it currently doesn't "
        'serve AO3 works. Use the original site, or fill the details in by hand.';
  }
  return switch ((error.site, error.statusCode)) {
    (_, null) => "Couldn't fetch details. Check your connection, or fill them in by hand.",
    ('AO3', 418) =>
      'AO3 is down or blocking requests (418). Your link is fine. Check otwstatus.org for '
          "AO3's status, or fill the details in by hand.",
    (_, 429) => '$site is rate limiting requests (429). Wait a few minutes, then try again.',
    (_, final int code) when const {403, 418, 503}.contains(code) || code >= 520 =>
      '$site is refusing requests ($code). This usually means maintenance or '
          'bot protection, not a bad link. Try again later, or fill the details in by hand.',
    (_, final code?) =>
      '$site returned an error ($code). Try again later, or fill the details in by hand.',
  };
}
