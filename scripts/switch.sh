#!/usr/bin/env bash
# 블루그린 전환 스크립트.
# 사용법: scripts/switch.sh <blue|green>
#   1) 대상 컨테이너의 /health 를 확인한다 (status ok + 기대한 판 번호).
#   2) 정상일 때만 nginx upstream 을 바꾸고, 설정 검사 후 무중단 reload 한다.
#   3) 프록시를 통해 새 판이 응답하는지 확인하고 걸린 시간을 출력한다.
source "$(dirname "$0")/common.sh"

target="${1:-}"
if [[ "$target" != "blue" && "$target" != "green" ]]; then
    echo "사용법: $0 <blue|green>" >&2
    exit 1
fi

port=$(color_port "$target")
tag=$(color_tag "$target")
expected_version="${tag#v}"
start=$(now_ms)

current=$(current_color)
log "===== 전환 시작: ${current:-unknown} -> $target ($tag, 127.0.0.1:$port) ====="
log "전환 전 프록시 /health: $(curl -sS --max-time 2 "$PROXY_URL/health" || echo '응답 없음')"

if [[ "$current" == "$target" ]]; then
    log "이미 $target 이 활성 상태입니다. 바꿀 것이 없습니다."
    exit 0
fi

# 1) 대상 health 확인 (최대 5번, 1초 간격)
healthy=0
for i in 1 2 3 4 5; do
    if body=$(health_of_port "$port" 2>/dev/null); then
        status=$(echo "$body" | json_get status)
        version=$(echo "$body" | json_get version)
        if [[ "$status" == "ok" && "$version" == "$expected_version" ]]; then
            log "[1/3] $target health 정상: $body"
            healthy=1
            break
        fi
        log "[1/3] $target health 이상 ($i/5): $body (기대 판 번호 $expected_version)"
    else
        log "[1/3] $target health 요청 실패 ($i/5)"
    fi
    sleep 1
done

if (( healthy == 0 )); then
    log "전환 중단: $target 이 정상이 아니므로 nginx 설정을 바꾸지 않습니다. (현재 ${current:-unknown} 유지)"
    exit 1
fi

# 2) upstream 교체 -> nginx -t -> reload. 검사에 실패하면 원래 파일로 되돌린다.
backup=$(mktemp)
$SUDO cp "$NGINX_UPSTREAM_FILE" "$backup"
printf '# active: %s %s\n# previous: %s\nserver 127.0.0.1:%s;\n' \
    "$target" "$tag" "${current:-none}" "$port" \
    | $SUDO tee "$NGINX_UPSTREAM_FILE" >/dev/null

if ! $SUDO nginx -t >/dev/null 2>&1; then
    $SUDO cp "$backup" "$NGINX_UPSTREAM_FILE"
    rm -f "$backup"
    log "전환 중단: nginx 설정 검사 실패. upstream 파일을 원래대로 되돌렸습니다."
    $SUDO nginx -t || true
    exit 1
fi
rm -f "$backup"
reload_nginx
log "[2/3] nginx upstream -> 127.0.0.1:$port, reload 완료"

# 3) 프록시를 통해 새 판이 응답하는지 확인 (최대 5초)
for _ in $(seq 1 50); do
    after=$(curl -sS --max-time 1 "$PROXY_URL/health" 2>/dev/null || true)
    if [[ "$(echo "$after" | json_get version)" == "$expected_version" ]]; then
        end=$(now_ms)
        log "[3/3] 전환 후 프록시 /health: $after"
        log "===== 전환 완료: ${current:-unknown} -> $target, 걸린 시간 $((end - start)) ms ====="
        exit 0
    fi
    sleep 0.1
done

log "경고: nginx 는 바꿨지만 5초 안에 프록시에서 $expected_version 응답을 확인하지 못했습니다: $after"
exit 1
