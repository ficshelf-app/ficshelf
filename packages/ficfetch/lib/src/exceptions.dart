import 'models.dart';

/// Base class for all exceptions thrown by `ficfetch`.
sealed class FicfetchException implements Exception {
  final String message;
  const FicfetchException(this.message);

  @override
  String toString() => '$runtimeType: $message';
}

/// The URL is not supported or malformed.
final class UnsupportedUrlException extends FicfetchException {
  const UnsupportedUrlException(super.message);
}

/// Authentication is required to access this story.
final class AuthRequiredException extends FicfetchException {
  const AuthRequiredException(super.message);
}

/// The story could not be found on the target site.
final class StoryNotFoundException extends FicfetchException {
  const StoryNotFoundException(super.message);
}

/// A response was received but could not be parsed into metadata.
final class ParseException extends FicfetchException {
  const ParseException(super.message);
}

/// The upstream fetch failed before a response was received
/// (timeout, block, transport error).
final class FetchException extends FicfetchException {
  const FetchException(
    super.message, {
    this.statusCode,
    this.site,
    this.fichub = false,
    this.declined = false,
  });

  /// The source answered but deliberately won't serve this fic: an author
  /// opt-out, a takedown or a delisted site. Retrying cannot change that.
  final bool declined;

  /// HTTP status of the refusing response, when there was one.
  final int? statusCode;

  /// The site that refused the request, when it was the fic's own site.
  final Site? site;

  /// FicHub refused the request.
  final bool fichub;
}

/// An authentication attempt failed (e.g. invalid username or password).
final class AuthFailedException extends FicfetchException {
  const AuthFailedException(super.message);
}

/// The story is too long to download without a login.
final class ChapterLimitException extends FicfetchException {
  const ChapterLimitException(super.message);
}

typedef UnsupportedUrlError = UnsupportedUrlException;
typedef AuthRequiredError = AuthRequiredException;
typedef StoryNotFoundError = StoryNotFoundException;
typedef ParseError = ParseException;
typedef FetchError = FetchException;
typedef AuthFailedError = AuthFailedException;
typedef ChapterLimitError = ChapterLimitException;
