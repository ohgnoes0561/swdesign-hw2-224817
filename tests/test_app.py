from fastapi.testclient import TestClient

from app.main import SEATS, app

client = TestClient(app)


def test_health_returns_ok():
    res = client.get("/health")
    assert res.status_code == 200
    body = res.json()
    assert body["status"] == "ok"
    assert "version" in body


def test_health_version_comes_from_env(monkeypatch):
    monkeypatch.setenv("APP_VERSION", "9.9.9")
    assert client.get("/health").json()["version"] == "9.9.9"


def test_seats_returns_only_available_seats():
    res = client.get("/seats")
    assert res.status_code == 200
    body = res.json()
    expected_ids = {s["id"] for s in SEATS if s["available"]}
    assert {s["id"] for s in body["seats"]} == expected_ids
    assert body["count"] == len(expected_ids)


def test_seat_item_has_id_and_zone():
    for seat in client.get("/seats").json()["seats"]:
        assert set(seat) >= {"id", "zone"}
