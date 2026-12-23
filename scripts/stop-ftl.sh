#!/usr/bin/env bash
set -euo pipefail
PREFIX="__PREFIX__"
PIDFILE="$PREFIX/var/run/pihole-FTL.pid"

if [[ ! -f "$PIDFILE" ]]; then
  echo "No PID file: $PIDFILE"
  exit 0
fi
PID="$(cat "$PIDFILE")"
if kill -0 "$PID" 2>/dev/null; then
  kill "$PID"
  echo "Stopped pihole-FTL ($PID)"
else
  echo "Process not running ($PID)"
fi
rm -f "$PIDFILE"
