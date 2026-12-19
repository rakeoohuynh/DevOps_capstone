#!/usr/bin/env bash
# Deploy trên VPS: kéo image mới từ Docker Hub và khởi động lại app.
# Được GitHub Actions và Jenkins gọi qua SSH (sau khi đã git pull source mới).
# Yêu cầu: VPS đã được Ansible cài đặt (có Docker và file .env).
#
# Cách dùng: bash scripts/deploy.sh <docker_username> <image_tag>
set -euo pipefail

DOCKER_USERNAME="${1:?Thiếu docker_username}"
IMAGE_TAG="${2:-latest}"
APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$APP_DIR"

if [ ! -f .env ]; then
  echo "Không thấy $APP_DIR/.env. Hãy chạy Ansible để cài đặt VPS trước." >&2
  exit 1
fi

# Cập nhật (hoặc thêm) một biến trong .env
set_env() {
  if grep -q "^$1=" .env; then
    sed -i "s|^$1=.*|$1=$2|" .env
  else
    echo "$1=$2" >> .env
  fi
}
set_env DOCKER_USERNAME "$DOCKER_USERNAME"
set_env IMAGE_TAG "$IMAGE_TAG"

echo "==> Kéo image ${DOCKER_USERNAME}/todo-{backend,frontend}:${IMAGE_TAG}"
docker compose pull backend frontend

echo "==> Khởi động app"
docker compose up -d --no-build --remove-orphans

if [ -f monitoring/.env ]; then
  echo "==> Cập nhật monitoring"
  (cd monitoring && docker compose up -d --remove-orphans)
fi

APP_PORT="$(grep -E '^APP_PORT=' .env | cut -d= -f2)"
APP_PORT="${APP_PORT:-80}"

echo "==> Kiểm tra http://localhost:${APP_PORT}/api/health"
for i in $(seq 1 20); do
  if curl -fsS "http://localhost:${APP_PORT}/api/health"; then
    echo
    echo "==> Deploy thành công (tag ${IMAGE_TAG})"
    docker image prune -f >/dev/null
    exit 0
  fi
  sleep 5
done

echo "==> Health check thất bại" >&2
docker compose ps
docker compose logs --tail=50 backend frontend
exit 1
