#!/usr/bin/env bash
# 직전 색으로 되돌린다. 내부적으로 switch.sh 를 그대로 쓴다.
# 사용법: scripts/rollback.sh          (직전 색으로)
#         scripts/rollback.sh blue     (지정한 색으로)
source "$(dirname "$0")/common.sh"

target="${1:-$(previous_color)}"
if [[ "$target" != "blue" && "$target" != "green" ]]; then
    echo "되돌아갈 색을 알 수 없습니다. 직접 지정하세요: $0 blue" >&2
    exit 1
fi

log "되돌리기 요청: $(current_color) -> $target"
exec "$ROOT_DIR/scripts/switch.sh" "$target"
