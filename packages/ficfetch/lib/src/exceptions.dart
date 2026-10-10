/// The URL is not supported or malformed.
class UnsupportedUrlError extends ArgumentError {
  UnsupportedUrlError(super.message);
}

/// Authentication is required to access this story.
class AuthRequiredError implements Exception {
  final String message;
  AuthRequiredError(this.message);

  @override
  String toString() => 'AuthRequiredError: $message';
}

/// The story could not be found on the target site.
class StoryNotFoundError implements Exception {
  final String message;
  StoryNotFoundError(this.message);

  @override
  String toString() => 'StoryNotFoundError: $message';
}

/// A response was received but could not be parsed into metadata.
class ParseError implements Exception {
  final String message;
  ParseError(this.message);

  @override
  String toString() => 'ParseError: $message';
}

/// The upstream fetch failed before a response was received
/// (timeout, block, transport error).
class FetchError implements Exception {
  final String message;
  FetchError(this.message);

  @override
  String toString() => 'FetchError: $message';
}
