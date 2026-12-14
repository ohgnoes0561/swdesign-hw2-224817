#!/usr/bin/env bash
# nginx 프록시 설정을 설치한다. 처음 한 번만 실행하면 된다.
source "$(dirname "$0")/common.sh"

$SUDO mkdir -p "$(dirname "$NGINX_UPSTREAM_FILE")"

if ! $SUDO test -f "$NGINX_UPSTREAM_FILE"; then
    printf '# active: blue %s\n# previous: none\nserver 127.0.0.1:%s;\n' "$BLUE_TAG" "$BLUE_PORT" \
        | $SUDO tee "$NGINX_UPSTREAM_FILE" >/dev/null
    log "upstream 파일 생성: blue (127.0.0.1:$BLUE_PORT)"
fi

sed -e "s#__PROXY_PORT__#${PROXY_PORT}#" \
    -e "s#__UPSTREAM_FILE__#${NGINX_UPSTREAM_FILE}#" \
    "$ROOT_DIR/deploy/nginx/lumadesk.conf.template" \
    | $SUDO tee "$NGINX_SITE_FILE" >/dev/null

$SUDO nginx -t
reload_nginx
log "nginx 설정 완료: 프록시 $PROXY_URL -> $(current_color)"
