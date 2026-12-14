---
Status: accepted (공개 테스트 배포)
---

# 공개 서버는 OCI VM 한 대에서 compose 덮어쓰기 파일과 Let's Encrypt로 띄운다

6단계까지는 로컬 실행만 했다. 휴대폰은 `https://<PC LAN IP>:8443`에 Caddy 로컬 CA 인증서로 접속했다(ADR-0004). 공개 테스트 배포에서는 OCI Always Free Ampere A1 VM 한 대(1 OCPU·6GB, Ubuntu 24.04 arm64)에서 Docker Compose로 띄운다. 주소는 개인 도메인의 서브도메인 `chzzz.binbinbin.dev`이고, Cloudflare DNS가 이 이름을 서버 공인 IP에 연결한다(프록시는 끔).

- **덮어쓰기 파일**: 루트 `docker-compose.yml`은 그대로 두고, `deploy/docker-compose.prod.yml`을 겹쳐서 운영 차이만 바꾼다.
  - Caddy는 `deploy/Caddyfile.prod`를 쓰고 80·443을 연다.
  - db 포트(5432)는 열지 않는다. frontend(3000)는 서버 localhost에만 연다.
  - MediaMTX가 브라우저에 알리는 ICE 후보는 서버 공인 IP(`WEBRTC_PUBLIC_IP`)로 넘긴다.
- **인증서**: `Caddyfile.prod`는 사이트 주소를 공개 도메인으로만 적는다. 그러면 Caddy가 Let's Encrypt 인증서를 자동으로 받고 갱신한다(HTTP-01, 포트 80). 80으로 들어온 요청은 HTTPS로 돌린다.
- **오토스케일 제외**: 5단계 Kubernetes·HPA 경로(`k8s/`)는 올리지 않는다. backend는 1대다. VM 한 대에서 여러 인스턴스를 띄워도 CPU가 1개뿐이라 얻는 것이 없다.
- **비밀값**: DB 비밀번호는 서버에서 임의로 만들어 서버의 `.env`에만 둔다. 토스는 문서용 테스트 키를 그대로 쓴다(실제 결제 없음).
- **배포**: 서버에서 `deploy/deploy.sh`를 실행한다. 이 스크립트는 `git pull --ff-only` 뒤 두 compose 파일로 `up -d --build`를 한다. 이미지는 서버(arm64)에서 직접 빌드한다.

## Considered Options

- **서버에만 운영 설정 두기**: 저장소는 그대로라 빠르다. 하지만 서버를 다시 만들면 설정이 사라지고, 발표에서 무엇을 바꿨는지 보여 줄 수 없다.
- **루트 Caddyfile을 환경변수로 로컬 CA·Let's Encrypt 겸용으로 바꾸기**: 파일 하나로 끝난다. 대신 로컬 실행(채점 경로)의 설정이 바뀌어 1~6단계 확인 절차를 다시 봐야 한다.
- **Cloudflare 프록시(주황 구름) 켜기**: HTTPS와 보호를 Cloudflare가 맡는다. 하지만 WebRTC 미디어(UDP 8189)는 프록시를 지나지 못해 어차피 서버 IP가 드러난다. 또 업로드 크기 제한(무료 100MB)이 500MB 업로드 한도와 맞지 않는다.
- **이미지를 PC에서 빌드해 레지스트리로 올리기**: 서버 빌드 시간이 줄지만 arm64 교차 빌드와 레지스트리 계정이 더 필요하다. 처음에는 서버 빌드로 하고 GitHub Actions를 붙일 때 다시 본다.

## Consequences

- 공인 인증서라 브라우저·휴대폰에서 경고가 뜨지 않는다. 앱(ADR-0013)은 인증서 오류가 나지 않으므로 지문을 묻지 않고 바로 연다. 지문 고정 규칙은 로컬 CA 서버에 연결할 때만 쓰인다.
- Let's Encrypt 인증서는 약 60일마다 갱신된다. 공인 인증서라 갱신해도 앱은 다시 묻지 않는다.
- 80·443·8189(UDP·TCP)를 OCI 보안 목록과 서버 iptables에서 연다. 22는 관리 PC IP만 연다.
- 서버가 한 대라 서버나 DB가 멈추면 서비스도 멈춘다. 백업은 아직 없다(공개 테스트용).
