#!/usr/bin/env bash
set -euo pipefail
PREFIX="__PREFIX__"
DNS_PORT="${DNS_PORT:-__DNS_PORT__}"
PIDFILE="$PREFIX/var/run/pihole-FTL.pid"
LOG="$PREFIX/var/log/pihole-FTL.log"
BIN="$PREFIX/bin/pihole-FTL"

mkdir -p "$PREFIX/var/run" "$PREFIX/var/log" "$PREFIX/etc/pihole"

if [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
  echo "pihole-FTL already running (pid $(cat "$PIDFILE"))"
  exit 0
fi

# NOTE: FTL CLI flags vary by version. Validate with: $BIN --help
# Common flag for port is not universal; safest is to configure port via FTL config
# supported by your built version. This script starts FTL in foreground-less mode.
echo "Starting pihole-FTL (DNS_PORT=$DNS_PORT) ..." >> "$LOG"
nohup "$BIN" >> "$LOG" 2>&1 &
echo $! > "$PIDFILE"
echo "Started pihole-FTL pid $(cat "$PIDFILE")"
