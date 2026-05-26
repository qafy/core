#!/bin/bash
set -euo pipefail

IMAGE="${IMAGE:-core-dev:trixie}"
CONTAINER="${CONTAINER:-core-dev}"
PLATFORM="${PLATFORM:-linux/amd64}"
SKIP_IMAGE=0
SKIP_CONTAINER=0

usage() {
  cat <<'EOF'
Usage: ./rebuild.sh [OPTIONS]

  (default)     Rebuild image, recreate container, install CORE
  --skip-image  Reuse existing image; recreate container and install CORE
  --quick       Reinstall CORE in the running container only (fastest)

Examples:
  ./rebuild.sh              # full rebuild (~5–10 min first time, faster after)
  ./rebuild.sh --skip-image # after Dockerfile changes are already built
  ./rebuild.sh --quick      # after editing Python/CORE source only
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --skip-image) SKIP_IMAGE=1 ;;
    --quick) SKIP_IMAGE=1; SKIP_CONTAINER=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1"; usage; exit 1 ;;
  esac
  shift
done

install_core() {
  docker exec "$CONTAINER" bash -c '
    set -euo pipefail
    export PATH="/root/.local/bin:$PATH"
    cd /core
    if [ ! -x venv/bin/python ]; then
      python3 -m venv venv
      venv/bin/pip install grpcio==1.69.0 grpcio-tools==1.69.0
    fi
    export PYTHON=/core/venv/bin/python
    inv install -p /usr --no-ospf --install-type debian
  '
  docker exec "$CONTAINER" pkill -f core-daemon 2>/dev/null || true
  docker exec -d "$CONTAINER" /opt/core/venv/bin/core-daemon
}

if [[ "$SKIP_IMAGE" -eq 0 ]]; then
  echo "Building Debian image ($IMAGE)..."
  DOCKER_BUILDKIT=1 docker build --platform "$PLATFORM" -t "$IMAGE" -f dockerfiles/Dockerfile.dev .
fi

if [[ "$SKIP_CONTAINER" -eq 0 ]]; then
  echo "Recreating container ($CONTAINER)..."
  docker rm -f "$CONTAINER" 2>/dev/null || true
  docker run --platform "$PLATFORM" --privileged --name "$CONTAINER" \
    -v "$(pwd):/core" \
    -d "$IMAGE"
else
  if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER"; then
    echo "Container '$CONTAINER' is not running. Start it with: docker start $CONTAINER"
    exit 1
  fi
fi

echo "Installing CORE from source..."
install_core

echo "Rebuild complete. Run ./run-gui.sh to open the GUI."
