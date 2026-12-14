"""LumaDesk 좌석 예약 API (과제용 최소 서비스)."""
import os

from fastapi import FastAPI

app = FastAPI(title="LumaDesk Seat API")

# 좌석 자료: 과제 조건에 따라 코드 안의 고정 목록을 쓴다.
SEATS = [
    {"id": "A-01", "zone": "quiet", "floor": 2, "available": True},
    {"id": "A-02", "zone": "quiet", "floor": 2, "available": False},
    {"id": "A-03", "zone": "quiet", "floor": 2, "available": True},
    {"id": "A-04", "zone": "quiet", "floor": 2, "available": True},
    {"id": "B-01", "zone": "open", "floor": 1, "available": False},
    {"id": "B-02", "zone": "open", "floor": 1, "available": True},
    {"id": "B-03", "zone": "open", "floor": 1, "available": True},
    {"id": "B-04", "zone": "open", "floor": 1, "available": False},
    {"id": "C-01", "zone": "room", "floor": 3, "available": True},
    {"id": "C-02", "zone": "room", "floor": 3, "available": False},
]

TRUTHY = {"1", "true", "yes", "on"}


def app_version() -> str:
    """판 번호. 이미지 빌드 때 태그에서 넣은 APP_VERSION 환경 변수를 읽는다."""
    return os.getenv("APP_VERSION", "dev")


def feature_seat_floor() -> bool:
    """기능 깃발: FEATURE_SEAT_FLOOR=true 이면 /seats 응답에 층 정보를 넣는다. 기본은 꺼짐."""
    return os.getenv("FEATURE_SEAT_FLOOR", "false").strip().lower() in TRUTHY


@app.get("/health")
def health() -> dict:
    return {
        "status": "ok",
        "version": app_version(),
        "features": {"seat_floor": feature_seat_floor()},
    }


@app.get("/seats")
def seats() -> dict:
    with_floor = feature_seat_floor()
    available = []
    for s in SEATS:
        if s["available"]:  # 버그: 조건이 뒤집혀 찬 좌석을 돌려준다
            continue
        item = {"id": s["id"], "zone": s["zone"]}
        if with_floor:
            item["floor"] = s["floor"]
        available.append(item)
    return {"version": app_version(), "count": len(available), "seats": available}
