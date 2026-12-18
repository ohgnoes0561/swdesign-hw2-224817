#!/usr/bin/env bash
# 모든 스크립트가 공유하는 설정과 함수.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_FILE="${CONFIG_FILE:-$ROOT_DIR/deploy/config.env}"
if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "설정 파일이 없습니다: $CONFIG_FILE" >&2
    exit 1
fi
# shellcheck disable=SC1090
source "$CONFIG_FILE"

if [[ "$IMAGE" == *YOUR_* ]]; then
    echo "deploy/config.env 의 IMAGE 를 본인 값으로 바꿔 주세요: $IMAGE" >&2
    exit 1
fi

LOG_DIR="$ROOT_DIR/logs"
mkdir -p "$LOG_DIR"

if [[ "$(id -u)" -ne 0 ]]; then SUDO="sudo"; else SUDO=""; fi
DOCKER="${DOCKER:-docker}"
PROXY_URL="http://127.0.0.1:${PROXY_PORT}"

# 밀리초는 bash 의 EPOCHREALTIME(초.마이크로초)로 직접 만든다.
# Ubuntu 의 uutils date 는 %3N 에서 앞자리 0을 빠뜨려(.033 -> 372) 시각이 뒤섞이고
# 걸린 시간이 음수로 나오는 문제가 있어 date 의 %N 을 쓰지 않는다.
ts() {
    local now=$EPOCHREALTIME
    local sec=${now%[.,]*} us=${now#*[.,]}
    printf '%(%Y-%m-%d %H:%M:%S)T.%s\n' "$sec" "${us:0:3}"
}
now_ms() {
    local now=$EPOCHREALTIME
    local sec=${now%[.,]*} us=${now#*[.,]}
    echo $(( sec * 1000 + 10#${us:0:3} ))
}
log()    { echo "[$(ts)] $*" | tee -a "$LOG_DIR/deploy.log"; }

color_port() {
    case "$1" in
        blue)  echo "$BLUE_PORT" ;;
        green) echo "$GREEN_PORT" ;;
        *) echo "색은 blue 또는 green 이어야 합니다: $1" >&2; return 1 ;;
    esac
}

color_tag() {
    case "$1" in
        blue)  echo "$BLUE_TAG" ;;
        green) echo "$GREEN_TAG" ;;
        *) echo "색은 blue 또는 green 이어야 합니다: $1" >&2; return 1 ;;
    esac
}

# JSON 문자열에서 "key":"value" 의 value 를 꺼낸다 (jq 없이).
json_get() {
    sed -n "s/.*\"$1\":\"\\([^\"]*\\)\".*/\\1/p"
}

# 해당 포트의 /health 응답 본문을 출력한다. 실패하면 0 이 아닌 값을 돌려준다.
health_of_port() {
    curl -fsS --max-time 2 "http://127.0.0.1:$1/health"
}

# 포트가 /health 에 status ok 로 답할 때까지 기다린다.
wait_healthy() {
    local port="$1" timeout_s="${2:-30}" body
    local deadline=$(( $(date +%s) + timeout_s ))
    while (( $(date +%s) < deadline )); do
        if body=$(health_of_port "$port" 2>/dev/null) && [[ "$(echo "$body" | json_get status)" == "ok" ]]; then
            echo "$body"
            return 0
        fi
        sleep 0.3
    done
    return 1
}

# upstream 파일 첫 줄 주석에서 현재 색을 읽는다.
current_color() {
    sed -n 's/^# active: \([a-z]*\).*/\1/p' "$NGINX_UPSTREAM_FILE" 2>/dev/null || true
}

previous_color() {
    sed -n 's/^# previous: \([a-z]*\).*/\1/p' "$NGINX_UPSTREAM_FILE" 2>/dev/null || true
}

reload_nginx() {
    if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet nginx; then
        $SUDO systemctl reload nginx
    else
        $SUDO nginx -s reload
    fi
}
