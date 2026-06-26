from fastapi.testclient import TestClient

from ficfetch.exceptions import AuthRequiredError
from ficfetch.main import _FETCHERS, app
from ficfetch.normalize import Site

client = TestClient(app)


def test_metadata_missing_url():
    response = client.get("/metadata")
    assert response.status_code == 400


def test_metadata_unsupported_url():
    response = client.get("/metadata?url=https://example.com/story/123")
    assert response.status_code == 400


def test_metadata_invalid_ao3_session():
    response = client.get(
        "/metadata?url=https://archiveofourown.org/works/12345",
        headers={"X-AO3-Session": "bad token!"},
    )
    assert response.status_code == 400


def test_metadata_ao3_session_accepts_base64():
    captured = {}

    async def fake_fetch(url, session_token=None):
        captured["session_token"] = session_token
        return {
            "title": "x", "author": "y", "url": url, "word_count": 0,
            "chapter_count": 0, "tags": [], "created_date": None,
            "updated_date": None, "site": "ao3", "status": "Completed",
            "description": None,
        }

    original = _FETCHERS[Site.AO3]
    _FETCHERS[Site.AO3] = fake_fetch
    try:
        response = client.get(
            "/metadata?url=https://archiveofourown.org/works/12345",
            headers={"X-AO3-Session": "abc%2Bdef%2Fghi%3Djkl"},
        )
        assert response.status_code == 200
        assert captured["session_token"] == "abc+def/ghi=jkl"
    finally:
        _FETCHERS[Site.AO3] = original


def test_metadata_restricted_ao3_requires_auth():
    async def fake_fetch(url, session_token=None):
        raise AuthRequiredError("AO3 work requires authentication")

    original = _FETCHERS[Site.AO3]
    _FETCHERS[Site.AO3] = fake_fetch
    try:
        response = client.get("/metadata?url=https://archiveofourown.org/works/12345")
        assert response.status_code == 401
    finally:
        _FETCHERS[Site.AO3] = original


def test_metadata_happy_path():
    async def fake_fetch(url, session_token=None):
        return {
            "title": "Test Story",
            "author": "Test Author",
            "url": url,
            "word_count": 1000,
            "chapter_count": 1,
            "tags": ["Drama"],
            "created_date": "2024-01-01",
            "updated_date": "2024-01-01",
            "site": "ao3",
            "status": "Completed",
            "description": "A test story.",
        }

    original = _FETCHERS[Site.AO3]
    _FETCHERS[Site.AO3] = fake_fetch
    try:
        response = client.get("/metadata?url=https://archiveofourown.org/works/12345")
        assert response.status_code == 200
        data = response.json()
        assert data["title"] == "Test Story"
        assert data["author"] == "Test Author"
        assert data["site"] == "ao3"
    finally:
        _FETCHERS[Site.AO3] = original
