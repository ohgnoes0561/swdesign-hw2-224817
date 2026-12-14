#!/usr/bin/env bash
# 블루(v0.1.0)와 그린(v0.2.0) 컨테이너를 서로 다른 포트로 띄운다.
# 사용법: scripts/run_containers.sh [blue|green|all]   (기본 all)
source "$(dirname "$0")/common.sh"

start_container() {
    local color="$1" tag port name
    tag=$(color_tag "$color")
    port=$(color_port "$color")
    name="lumadesk-$color"

    log "[$color] $IMAGE:$tag 받기"
    $DOCKER pull -q "$IMAGE:$tag"

    $DOCKER rm -f "$name" >/dev/null 2>&1 || true
    $DOCKER run -d --name "$name" \
        --restart unless-stopped \
        -p "127.0.0.1:$port:8000" \
        "$IMAGE:$tag" >/dev/null

    local body
    if body=$(wait_healthy "$port" 30); then
        log "[$color] $name 실행 중 (127.0.0.1:$port) /health -> $body"
    else
        log "[$color] $name 이 30초 안에 정상이 되지 않았습니다"
        $DOCKER logs --tail 20 "$name" || true
        return 1
    fi
}

target="${1:-all}"
case "$target" in
    all)        start_container blue; start_container green ;;
    blue|green) start_container "$target" ;;
    *) echo "사용법: $0 [blue|green|all]" >&2; exit 1 ;;
esac

$DOCKER ps --filter "name=lumadesk-" --format 'table {{.Names}}\t{{.Image}}\t{{.Ports}}\t{{.Status}}'
