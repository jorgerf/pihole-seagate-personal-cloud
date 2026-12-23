#!/usr/bin/env bash
set -euo pipefail
PREFIX="${PREFIX:-/media/internal_1/pihole}"

echo "Stopping Pi-hole services (best-effort)..."
"$PREFIX/bin/stop-ftl.sh" 2>/dev/null || true
if [[ -f "$PREFIX/var/run/lighttpd-pihole.pid" ]]; then
  PID="$(cat "$PREFIX/var/run/lighttpd-pihole.pid")"
  kill "$PID" 2>/dev/null || true
  rm -f "$PREFIX/var/run/lighttpd-pihole.pid"
fi

echo "NOTE: If you changed router DNS to this NAS, revert it to your previous DNS."
echo "If you replaced NAS system configs, restore from $PREFIX/backup/."
