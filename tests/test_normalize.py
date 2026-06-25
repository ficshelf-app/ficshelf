import pytest
from ficfetch.normalize import normalize_url, Site


@pytest.mark.parametrize("url,expected", [
    ("https://archiveofourown.org/works/16957743", "https://archiveofourown.org/works/16957743"),
    ("https://archiveofourown.com/works/16957743", "https://archiveofourown.org/works/16957743"),
    ("https://ao3.org/works/16957743", "https://archiveofourown.org/works/16957743"),
])
def test_normalize_ao3(url, expected):
    canonical, site = normalize_url(url)
    assert canonical == expected
    assert site == Site.AO3


def test_normalize_ffn():
    canonical, site = normalize_url("https://m.fanfiction.net/s/5782108/1/Harry-Potter-and-the-Methods-of-Rationality")
    assert canonical == "https://www.fanfiction.net/s/5782108/1/Harry-Potter-and-the-Methods-of-Rationality"
    assert site == Site.FANFICTION_NET


def test_normalize_siye():
    canonical, site = normalize_url("https://www.siye.co.uk/viewstory.php?sid=130812")
    assert canonical == "https://siye.co.uk/viewstory.php?sid=130812"
    assert site == Site.SIYE


def test_normalize_unsupported():
    with pytest.raises(ValueError):
        normalize_url("https://example.com/story/123")
