# swdesign-hw2-224817: 좌석 예약 서비스의 릴리스 자동화와 무중단 배포

- 저장소: https://github.com/ohgnoes0561/swdesign-hw2-224817
- 작성: 224817 장성호

LumaDesk 좌석 예약 API를 **태그 기반으로 릴리스**(GitHub Actions → ghcr.io)하고,
nginx 프록시 하나로 **블루그린 전환과 되돌리기**를 하는 저장소입니다.

```
 git tag v0.2.0 && git push --tags
        │
        ▼
 GitHub Actions (release.yml)
   test ──(통과할 때만)──▶ build & smoke test ──▶ ghcr.io/ohgnoes0561/swdesign-hw2-224817:v0.2.0
                                                        │  docker pull
                                                        ▼
 실습 VM                     ┌──────────────▶ lumadesk-blue  (v0.1.0) 127.0.0.1:8081
   client ─▶ nginx :8080 ────┤
                             └ ─ ─ ─ ─ ─ ─ ─▶ lumadesk-green (v0.2.0) 127.0.0.1:8082
             (switch.sh 가 upstream 한 줄을 바꾸고 reload)
```

## 구성

| 경로 | 내용 |
|---|---|
| `app/main.py` | API. `GET /health`, `GET /seats` |
| `tests/` | pytest 테스트 |
| `Dockerfile` | 이미지. 판 번호는 빌드 인자 `APP_VERSION` 으로 태그에서 받음 |
| `.github/workflows/release.yml` | `v*` 태그 push → test → (통과 시) 빌드·스모크 테스트·ghcr.io push |
| `deploy/config.env` | VM 배포 설정 (이미지 이름, 포트) |
| `deploy/nginx/lumadesk.conf.template` | nginx 프록시 설정 |
| `scripts/switch.sh` | 블루그린 전환 (health 확인 → nginx 전환 → 프록시로 확인) |
| `scripts/rollback.sh` | 직전 색으로 되돌리기 (switch.sh 사용) |
| `scripts/bench_switch.sh` | 전환 중 실패 응답 수 측정 |
| `scripts/bench_restart.sh` | 비교용: 같은 포트에서 멈추고 다시 띄우기 측정 |
| `scripts/status.sh` | 현재 상태 보기 |
| `scripts/feature_flag_demo.sh` | 기능 깃발 켜기/끄기 데모 |

## API

```
GET /health  -> {"status":"ok","version":"0.2.0","features":{"seat_floor":false}}
GET /seats   -> {"version":"0.1.0","count":6,"seats":[{"id":"A-01","zone":"quiet"}, ...]}
```

## 실행 순서

### 0. 준비 (VM, 처음 한 번)

```bash
sudo apt-get install -y nginx curl          # Docker 는 설치되어 있다고 가정
git clone https://github.com/ohgnoes0561/swdesign-hw2-224817.git
cd swdesign-hw2-224817
cat deploy/config.env                       # 이미지 이름, 포트 확인
```

ghcr.io 패키지가 비공개라면 VM 에서 로그인합니다 (`read:packages` 권한 토큰):

```bash
echo <TOKEN> | docker login ghcr.io -u ohgnoes0561 --password-stdin
```

### 1. 릴리스

```bash
git tag v0.1.0 && git push origin v0.1.0
# (기능 추가 커밋 후)
git tag v0.2.0 && git push origin v0.2.0
```

Actions 탭에서 `test` 가 통과한 뒤에만 `build & push image` 가 실행되고,
`ghcr.io/ohgnoes0561/swdesign-hw2-224817:v0.1.0` 처럼 태그와 같은 이름의 이미지가 올라갑니다.
테스트가 실패하면 `build & push image` 는 실행되지 않으며 이미지도 생기지 않습니다.

### 2. 컨테이너 실행

```bash
./scripts/setup_nginx.sh        # nginx 프록시(:8080) 설치, 처음엔 블루를 가리킴
./scripts/run_containers.sh     # 블루 v0.1.0 :8081, 그린 v0.2.0 :8082
./scripts/status.sh
```

### 3. 전환 (블루 → 그린)

```bash
./scripts/switch.sh green              # 전환만
./scripts/bench_switch.sh green        # 전환하면서 0.1초 간격으로 실패 응답 측정
./scripts/bench_restart.sh             # 비교: 같은 포트에서 멈추고 다시 띄우기
```

`switch.sh` 는 그린의 `/health` 가 `status: ok` 이고 판 번호가 맞을 때만 nginx 를 바꿉니다.
바꾼 뒤 `nginx -t` 로 검사하고, 실패하면 원래 설정으로 되돌립니다.

### 4. 되돌리기 (그린 → 블루)

```bash
./scripts/rollback.sh                  # 직전 색(블루)으로
./scripts/bench_switch.sh blue         # 되돌리면서 실패 응답 수와 걸린 시간 측정
```

### 5. 기능 깃발 (v0.2.0)

v0.2.0 은 `/seats` 응답에 좌석의 층(`floor`) 정보를 넣는 기능을 가지고 있고,
환경 변수 `FEATURE_SEAT_FLOOR` 로 켜고 끕니다 (기본 꺼짐). 이미지는 다시 빌드하지 않습니다.

```bash
./scripts/feature_flag_demo.sh         # 같은 이미지를 깃발 false -> true -> false 로 띄워 응답 비교
```

```
FEATURE_SEAT_FLOOR=false  -> {"id":"A-01","zone":"quiet"}
FEATURE_SEAT_FLOOR=true   -> {"id":"A-01","zone":"quiet","floor":2}
```

측정 기록은 `logs/` 아래 CSV 와 `logs/deploy.log` 에 남습니다.
