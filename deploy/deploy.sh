#!/usr/bin/env bash
# 공개 서버에서 실행한다: 최신 main을 받아 운영용 설정으로 다시 빌드·실행한다.
#   ssh ubuntu@<서버> 'bash ~/chzzz/deploy/deploy.sh'
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f .env ] || { echo ".env가 없다. deploy/.env.prod.example을 복사해서 채운다." >&2; exit 1; }

git pull --ff-only
docker compose -f docker-compose.yml -f deploy/docker-compose.prod.yml up -d --build --remove-orphans
docker compose -f docker-compose.yml -f deploy/docker-compose.prod.yml ps
docker image prune -f >/dev/null
