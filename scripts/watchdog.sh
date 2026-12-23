#!/usr/bin/env bash
set -euo pipefail
# Cron @reboot / periodic watchdog fallback when initng service is not wired.
# Example cron (NAS): @reboot /media/internal_1/pihole/bin/watchdog.sh

PREFIX="${PREFIX:-/media/internal_1/pihole}"
FTL_PID="$PREFIX/var/run/pihole-FTL.pid"
ADMIN_PID="$PREFIX/var/run/lighttpd-pihole.pid"

if [[ ! -f "$FTL_PID" ]] || ! kill -0 "$(cat "$FTL_PID")" 2>/dev/null; then
  "$PREFIX/bin/start-ftl.sh" || true
fi

if [[ ! -f "$ADMIN_PID" ]] || ! kill -0 "$(cat "$ADMIN_PID")" 2>/dev/null; then
  "$PREFIX/bin/start-admin.sh" || true
fi
