import pytest
from datetime import datetime, timezone
from ficfetch.scrapers.common import parse_int, iso_date, iso_from_timestamp


def test_parse_int():
    assert parse_int("5,873") == 5873
    assert parse_int("  122  ") == 122
    assert parse_int(None) is None
    assert parse_int("") is None


def test_iso_date():
    assert iso_date("2018-12-12") == "2018-12-12"
    assert iso_date("2026.02.20") == "2026-02-20"
    assert iso_date("3/14/2015") == "2015-03-14"
    assert iso_date(None) is None


def test_iso_from_timestamp():
    assert iso_from_timestamp("1426348782") == "2015-03-14"
    assert iso_from_timestamp(None) is None
