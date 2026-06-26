class UnsupportedUrlError(ValueError):
    """URL is not supported or malformed."""


class AuthRequiredError(Exception):
    """Authentication is required to access this story."""


class StoryNotFoundError(Exception):
    """Story could not be found on the target site."""


class ParseError(Exception):
    """Response received but could not be parsed into metadata."""


class FetchError(Exception):
    """Upstream fetch failed before a response was received (timeout, block, transport error)."""
