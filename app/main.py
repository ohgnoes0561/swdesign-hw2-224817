"""LumaDesk 좌석 예약 API (과제용 최소 서비스)."""
import os

from fastapi import FastAPI

app = FastAPI(title="LumaDesk Seat API")

# 좌석 자료: 과제 조건에 따라 코드 안의 고정 목록을 쓴다.
SEATS = [
    {"id": "A-01", "zone": "quiet", "available": True},
    {"id": "A-02", "zone": "quiet", "available": False},
    {"id": "A-03", "zone": "quiet", "available": True},
    {"id": "A-04", "zone": "quiet", "available": True},
    {"id": "B-01", "zone": "open", "available": False},
    {"id": "B-02", "zone": "open", "available": True},
    {"id": "B-03", "zone": "open", "available": True},
    {"id": "B-04", "zone": "open", "available": False},
    {"id": "C-01", "zone": "room", "available": True},
    {"id": "C-02", "zone": "room", "available": False},
]


def app_version() -> str:
    """판 번호. 이미지 빌드 때 태그에서 넣은 APP_VERSION 환경 변수를 읽는다."""
    return os.getenv("APP_VERSION", "dev")


@app.get("/health")
def health() -> dict:
    return {"status": "ok", "version": app_version()}


@app.get("/seats")
def seats() -> dict:
    available = [
        {"id": s["id"], "zone": s["zone"]} for s in SEATS if s["available"]
    ]
    return {"version": app_version(), "count": len(available), "seats": available}
