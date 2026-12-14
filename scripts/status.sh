#!/usr/bin/env bash
# 현재 상태 한눈에 보기: 활성 색, 컨테이너, 각 포트와 프록시의 /health
source "$(dirname "$0")/common.sh"

echo "활성 색       : $(current_color) (직전: $(previous_color))"
echo "upstream 파일 :"
sed 's/^/    /' "$NGINX_UPSTREAM_FILE"
echo
$DOCKER ps --filter "name=lumadesk-" --format 'table {{.Names}}\t{{.Image}}\t{{.Ports}}\t{{.Status}}'
echo
for color in blue green; do
    port=$(color_port "$color")
    printf '%-6s (127.0.0.1:%s) /health : %s\n' "$color" "$port" "$(health_of_port "$port" 2>/dev/null || echo '응답 없음')"
done
printf 'proxy  (%s) /health : %s\n' "$PROXY_URL" "$(curl -sS --max-time 2 "$PROXY_URL/health" 2>/dev/null || echo '응답 없음')"
