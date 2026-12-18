#!/usr/bin/env bash
# 블루그린 전환(또는 되돌리기) 중 실패 응답 수를 잰다.
# 사용법: scripts/bench_switch.sh <green|blue>
#   측정 시작 -> 3초 대기 -> switch.sh 실행 -> 3초 대기 -> 측정 종료 및 요약
source "$(dirname "$0")/common.sh"

target="${1:?사용법: $0 <green|blue>}"
csv="$LOG_DIR/bench_switch_to_${target}_$(date +%Y%m%d_%H%M%S).csv"

# sudo 비밀번호를 측정 전에 미리 받아 둔다 (입력 대기 시간이 전환 시간에 섞이지 않게).
if [[ -n "$SUDO" ]]; then $SUDO -v; fi

log "### 블루그린 측정 시작 (-> $target), 기록: $csv"
"$ROOT_DIR/scripts/measure.sh" "$csv" &
measure_pid=$!

sleep 3
"$ROOT_DIR/scripts/switch.sh" "$target" || log "switch.sh 가 실패로 끝났습니다"
sleep 3

kill -TERM "$measure_pid"
wait "$measure_pid" || true
