#!/usr/bin/env bash
set -euo pipefail
PREFIX="__PREFIX__"
CONF="$PREFIX/etc/lighttpd.pihole.conf"
PIDFILE="$PREFIX/var/run/lighttpd-pihole.pid"
LOG="$PREFIX/var/log/lighttpd-admin-start.log"

mkdir -p "$PREFIX/var/run" "$PREFIX/var/log"
[[ -f "$CONF" ]] || { echo "Missing config: $CONF" >&2; exit 1; }
[[ -x "$PREFIX/bin/php-cgi" ]] || { echo "Missing php-cgi: $PREFIX/bin/php-cgi" >&2; exit 1; }

if [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
  echo "Admin lighttpd already running (pid $(cat "$PIDFILE"))"
  exit 0
fi

/usr/sbin/lighttpd -f "$CONF" >> "$LOG" 2>&1 &
echo $! > "$PIDFILE"
echo "Started Pi-hole admin lighttpd pid $(cat "$PIDFILE")"
