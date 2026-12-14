import pytest
from fastapi.testclient import TestClient

from app.main import SEATS, app

client = TestClient(app)


@pytest.fixture(autouse=True)
def clean_env(monkeypatch):
    monkeypatch.delenv("APP_VERSION", raising=False)
    monkeypatch.delenv("FEATURE_SEAT_FLOOR", raising=False)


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


# ---- 기능 깃발: FEATURE_SEAT_FLOOR ----

def test_floor_hidden_by_default():
    for seat in client.get("/seats").json()["seats"]:
        assert "floor" not in seat
    assert client.get("/health").json()["features"]["seat_floor"] is False


@pytest.mark.parametrize("value", ["true", "TRUE", "1", "yes", "on"])
def test_floor_shown_when_flag_on(monkeypatch, value):
    monkeypatch.setenv("FEATURE_SEAT_FLOOR", value)
    seats = client.get("/seats").json()["seats"]
    floors = {s["id"]: s["floor"] for s in SEATS}
    assert seats and all(seat["floor"] == floors[seat["id"]] for seat in seats)
    assert client.get("/health").json()["features"]["seat_floor"] is True


@pytest.mark.parametrize("value", ["false", "0", "off", ""])
def test_floor_hidden_when_flag_off(monkeypatch, value):
    monkeypatch.setenv("FEATURE_SEAT_FLOOR", value)
    for seat in client.get("/seats").json()["seats"]:
        assert "floor" not in seat
