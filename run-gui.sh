#!/bin/bash
set -euo pipefail

CONTAINER="${CONTAINER:-core-dev}"
# Always use the Docker-friendly display. Do not inherit $DISPLAY from the Mac
# shell — stricter XQuartz setups set it to a local socket path like:
# /private/tmp/com.apple.launchd.../org.xquartz:0
# which does not work inside a Linux container.
DOCKER_DISPLAY="${DOCKER_DISPLAY:-host.docker.internal:0}"

if ! pgrep -x Xquartz >/dev/null 2>&1; then
  echo "Starting XQuartz..."
  open -a XQuartz
  sleep 3
fi

if ! lsof -nP -iTCP:6000 -sTCP:LISTEN >/dev/null 2>&1; then
  echo "XQuartz is not listening on port 6000."
  echo "Enable XQuartz -> Settings -> Security -> Allow connections from network clients,"
  echo "then quit and reopen XQuartz."
  exit 1
fi

xhost +localhost >/dev/null 2>&1 || true
xhost +127.0.0.1 >/dev/null 2>&1 || true
ip=$(ipconfig getifaddr en0 2>/dev/null || true)
if [ -n "$ip" ]; then
  xhost +"$ip" >/dev/null 2>&1 || true
fi

if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER"; then
  echo "Container '$CONTAINER' is not running. Start it first with ./rebuild.sh or:"
  echo "  docker start $CONTAINER"
  exit 1
fi

if ! docker exec -e DISPLAY="$DOCKER_DISPLAY" "$CONTAINER" xdpyinfo >/dev/null 2>&1; then
  echo "Cannot reach XQuartz from the container (DISPLAY=$DOCKER_DISPLAY)."
  if ! docker exec "$CONTAINER" command -v xdpyinfo >/dev/null 2>&1; then
    echo "xdpyinfo is missing in the container. Rebuild with: ./rebuild.sh"
  else
    echo "Try restarting XQuartz, then run this script again."
  fi
  exit 1
fi

docker exec "$CONTAINER" pgrep -f core-daemon >/dev/null 2>&1 \
  || docker exec -d "$CONTAINER" /opt/core/venv/bin/core-daemon

# Remove stale session dirs left after a crash/restart (avoids "File exists: /tmp/pycore.N")
docker exec "$CONTAINER" bash -c 'rm -rf /tmp/pycore.* 2>/dev/null || true'

if docker exec "$CONTAINER" pgrep -f core-gui >/dev/null 2>&1; then
  echo "core-gui is already running in $CONTAINER"
  exit 0
fi

echo "Launching core-gui (DISPLAY=$DOCKER_DISPLAY)..."
docker exec -d -e DISPLAY="$DOCKER_DISPLAY" "$CONTAINER" /opt/core/venv/bin/core-gui
sleep 2

if docker exec "$CONTAINER" pgrep -f core-gui >/dev/null 2>&1; then
  echo "Done. The CORE GUI should appear in XQuartz shortly."
else
  echo "core-gui exited immediately. Check logs with:"
  echo "  docker exec -e DISPLAY=$DOCKER_DISPLAY $CONTAINER /opt/core/venv/bin/core-gui"
  exit 1
fi
