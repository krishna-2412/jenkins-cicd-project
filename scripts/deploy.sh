#!/usr/bin/env bash
# Usage: deploy.sh <image>
# Replaces the running container with the new image.
# If the health check fails, it rolls back to the previous image automatically.

set -euo pipefail

IMAGE="$1"
NAME="myapp"
PORT="${PORT:-8081}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Remember what is running now, so we can roll back
PREV_IMAGE=$(docker inspect --format '{{.Config.Image}}' "$NAME" 2>/dev/null || echo "")
echo "Currently running: ${PREV_IMAGE:-nothing}"
echo "Deploying:         $IMAGE"

docker rm -f "$NAME" >/dev/null 2>&1 || true
docker run -d --name "$NAME" -p "$PORT:80" --restart unless-stopped "$IMAGE"

if bash "$SCRIPT_DIR/smoke_test.sh" "http://localhost:$PORT"; then
    echo "DEPLOY OK: $IMAGE is live on port $PORT"
else
    echo "HEALTH CHECK FAILED: rolling back"
    docker rm -f "$NAME" >/dev/null 2>&1 || true
    if [ -n "$PREV_IMAGE" ]; then
        docker run -d --name "$NAME" -p "$PORT:80" --restart unless-stopped "$PREV_IMAGE"
        echo "ROLLED BACK to $PREV_IMAGE"
    fi
    exit 1
fi
