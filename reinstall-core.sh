#!/bin/bash
# Fast path: reinstall only the Python package (no Docker image, no C rebuild).
set -euo pipefail
CONTAINER="${CONTAINER:-core-dev}"

if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER"; then
  echo "Container '$CONTAINER' is not running."
  exit 1
fi

docker exec "$CONTAINER" bash -c '
  set -euo pipefail
  export PATH="/root/.local/bin:$PATH"
  cd /core/daemon
  . /opt/core/venv/bin/activate
  poetry install --only main
'
echo "Python package reinstalled."
