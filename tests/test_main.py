from fastapi.testclient import TestClient
from ficfetch.main import app

client = TestClient(app)


def test_metadata_missing_url():
    response = client.get("/metadata")
    assert response.status_code == 400


def test_metadata_unsupported_url():
    response = client.get("/metadata?url=https://example.com/story/123")
    assert response.status_code == 400
