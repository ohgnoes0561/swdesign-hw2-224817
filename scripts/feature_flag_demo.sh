#!/usr/bin/env bash
# 기능 깃발 데모: 같은 이미지(v0.2.0)를 다시 빌드하지 않고,
# 컨테이너 실행 설정(-e FEATURE_SEAT_FLOOR)만 바꿔 층 정보가 꺼지고 켜지는 것을 보인다.
# 운영 중인 블루/그린과 겹치지 않게 FLAG_DEMO_PORT 에 따로 띄운다.
# 사용법: scripts/feature_flag_demo.sh
source "$(dirname "$0")/common.sh"

name="lumadesk-flag-demo"
image="$IMAGE:$GREEN_TAG"
port="$FLAG_DEMO_PORT"

$DOCKER pull -q "$image" >/dev/null
image_id=$($DOCKER image inspect --format '{{.Id}}' "$image")
log "### 기능 깃발 데모: $image (image id ${image_id:7:12}), 포트 $port"

pretty() { python3 -m json.tool --no-ensure-ascii 2>/dev/null || cat; }

for flag in false true false; do
    $DOCKER rm -f "$name" >/dev/null 2>&1 || true
    $DOCKER run -d --name "$name" -p "127.0.0.1:$port:8000" \
        -e FEATURE_SEAT_FLOOR="$flag" "$image" >/dev/null
    wait_healthy "$port" 30 >/dev/null

    run_image=$($DOCKER inspect --format '{{.Image}}' "$name")
    run_env=$($DOCKER inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$name" | grep '^FEATURE_SEAT_FLOOR=')
    echo
    log "--- $run_env  (컨테이너 image id ${run_image:7:12}) ---"
    echo "\$ curl $port/health"
    curl -sS "http://127.0.0.1:$port/health"; echo
    echo "\$ curl $port/seats"
    curl -sS "http://127.0.0.1:$port/seats" | pretty
done

$DOCKER rm -f "$name" >/dev/null
echo
log "세 번 모두 같은 이미지(${image_id:7:12})로 실행했고, 바꾼 것은 환경 변수뿐입니다."
