import 'package:ficfetch/ficfetch.dart';

String fetchFailureMessage(FetchError error) {
  final site = error.site ?? 'The site';
  return switch (error.statusCode) {
    null => "Couldn't fetch details. Check your connection, or fill them in by hand.",
    429 => '$site is rate limiting requests (429). Wait a few minutes, then try again.',
    403 || 418 || 503 || >= 520 =>
      '$site is refusing requests (${error.statusCode}). This usually means maintenance or '
          'bot protection, not a bad link. Try again later, or fill the details in by hand.',
    final code =>
      '$site returned an error ($code). Try again later, or fill the details in by hand.',
  };
}
