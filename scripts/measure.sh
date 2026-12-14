#!/usr/bin/env bash
# 프록시에 MEASURE_INTERVAL(기본 0.1초) 간격으로 계속 요청을 보내 결과를 CSV 로 남긴다.
# SIGINT/SIGTERM 을 받으면 멈추고 요약을 출력한다.
# 사용법: scripts/measure.sh <출력.csv> [대상 URL]
source "$(dirname "$0")/common.sh"

out="${1:?사용법: $0 <출력.csv> [URL]}"
url="${2:-$PROXY_URL/health}"
interval="${MEASURE_INTERVAL:-0.1}"
body_file=$(mktemp)

echo "time,http_code,version,latency_s" > "$out"

stop=0
trap 'stop=1' INT TERM

while (( stop == 0 )); do
    # 실패하면 curl 은 http_code 000 을 낸다.
    result=$(curl -s -o "$body_file" -w '%{http_code} %{time_total}' --max-time 1 "$url" || true)
    code="${result%% *}"
    latency="${result##* }"
    version=$(json_get version < "$body_file" || true)
    echo "$(ts),$code,${version:--},$latency" >> "$out"
    : > "$body_file"
    sleep "$interval" &
    wait $! || true
done

rm -f "$body_file"
"$ROOT_DIR/scripts/summarize.sh" "$out"
