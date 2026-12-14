#!/usr/bin/env bash
# 비교용: 예전 방식(같은 포트에서 컨테이너를 멈추고 새 이미지로 다시 띄우기) 중 실패 응답 수를 잰다.
#   프록시는 블루 포트(BLUE_PORT)를 가리킨 채로 두고,
#   그 포트의 v0.1.0 컨테이너를 멈춘 뒤 같은 포트에 v0.2.0 을 띄운다.
# 측정이 끝나면 블루 포트를 원래 v0.1.0 으로 되돌린다.
source "$(dirname "$0")/common.sh"

if [[ "$(current_color)" != "blue" ]]; then
    log "프록시가 블루를 가리키도록 먼저 되돌립니다"
    "$ROOT_DIR/scripts/switch.sh" blue
fi

csv="$LOG_DIR/bench_restart_$(date +%Y%m%d_%H%M%S).csv"
name="lumadesk-blue"

log "### 같은 포트 교체 측정 시작 ($BLUE_TAG -> $GREEN_TAG, 포트 $BLUE_PORT), 기록: $csv"
"$ROOT_DIR/scripts/measure.sh" "$csv" &
measure_pid=$!

sleep 3
t0=$(now_ms)
log "컨테이너 멈춤: $name ($BLUE_TAG)"
$DOCKER stop "$name" >/dev/null
$DOCKER rm "$name" >/dev/null
log "같은 포트로 새 이미지 실행: $IMAGE:$GREEN_TAG"
$DOCKER run -d --name "$name" --restart unless-stopped \
    -p "127.0.0.1:$BLUE_PORT:8000" "$IMAGE:$GREEN_TAG" >/dev/null
wait_healthy "$BLUE_PORT" 30 >/dev/null
t1=$(now_ms)
log "새 컨테이너 정상 응답까지 $((t1 - t0)) ms"
sleep 3

kill -TERM "$measure_pid"
wait "$measure_pid" || true

log "블루 포트를 원래 $BLUE_TAG 로 복구합니다"
"$ROOT_DIR/scripts/run_containers.sh" blue >/dev/null
log "복구 완료"
