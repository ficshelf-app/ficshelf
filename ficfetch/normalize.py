import re
from enum import StrEnum
from urllib.parse import parse_qs, urlparse

from ficfetch.exceptions import UnsupportedUrlError


class Site(StrEnum):
    AO3 = "ao3"
    FANFICTION_NET = "fanfiction_net"
    SIYE = "siye"


_AO3_HOSTS = {
    "archiveofourown.org",
    "archiveofourown.com",
    "archiveofourown.net",
    "archiveofourown.gay",
    "ao3.org",
    "www.ao3.org",
}


def normalize_url(url: str) -> tuple[str, Site]:
    parsed = urlparse(url.strip())
    host = (parsed.hostname or "").lower()
    if host.startswith("www."):
        host = host[4:]

    if host in _AO3_HOSTS:
        m = re.search(r"/works/(\d+)", parsed.path)
        if not m:
            raise UnsupportedUrlError("Invalid AO3 URL: missing work id")
        return f"https://archiveofourown.org/works/{m.group(1)}", Site.AO3

    if host in {"fanfiction.net", "www.fanfiction.net", "m.fanfiction.net"}:
        m = re.match(r"/s/(\d+)", parsed.path)
        if not m:
            raise UnsupportedUrlError("Invalid FanFiction.net URL: missing story id")
        parts = parsed.path.strip("/").split("/")
        slug = parts[3] if len(parts) > 3 else ""
        return f"https://www.fanfiction.net/s/{m.group(1)}/1/{slug}", Site.FANFICTION_NET

    if host in {"siye.co.uk", "www.siye.co.uk"}:
        sid = parse_qs(parsed.query).get("sid", [None])[0]
        if not sid:
            raise UnsupportedUrlError("Invalid SIYE URL: missing sid")
        return f"https://siye.co.uk/viewstory.php?sid={sid}", Site.SIYE

    raise UnsupportedUrlError(f"Unsupported URL host: {host}")
