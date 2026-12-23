#!/usr/bin/env bash
set -euo pipefail

# Manual installer for Pi-hole-on-Seagate-Personal-Cloud (experimental)
# Run as root ON THE NAS.

PREFIX_DEFAULT="/media/internal_1/pihole"
PORT_DEFAULT="8088"
DNS_PORT_DEFAULT="53"

PREFIX="${PREFIX:-$PREFIX_DEFAULT}"
UI_PORT="${UI_PORT:-$PORT_DEFAULT}"
DNS_PORT="${DNS_PORT:-$DNS_PORT_DEFAULT}"
SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

log() { printf '[install] %s\n' "$*"; }
warn() { printf '[install][WARN] %s\n' "$*" >&2; }
die() { printf '[install][ERROR] %s\n' "$*" >&2; exit 1; }

[[ "$(id -u)" -eq 0 ]] || die "Run as root on the NAS"
[[ -d /media/internal_1 ]] || die "/media/internal_1 not found (unexpected device)"

for f in "$SRC_DIR/dist/pihole-FTL" "$SRC_DIR/dist/php-cgi"; do
  [[ -f "$f" ]] || die "Missing artifact: $f (build/provide it first; see docs/INSTALL.md)"
done

log "Installing to $PREFIX (UI port $UI_PORT, DNS port $DNS_PORT)"
mkdir -p "$PREFIX/bin" "$PREFIX/etc" "$PREFIX/etc/pihole" "$PREFIX/var/log" "$PREFIX/var/run" "$PREFIX/www/admin" "$PREFIX/scripts"

# Backup existing NAS lighttpd config if present
if [[ -f /etc/lighttpd/lighttpd.conf ]]; then
  mkdir -p "$PREFIX/backup"
  cp -a /etc/lighttpd/lighttpd.conf "$PREFIX/backup/lighttpd.conf.bak.$(date +%Y%m%d%H%M%S)" || true
  log "Backed up /etc/lighttpd/lighttpd.conf"
fi

# Install binaries
install -m 0755 "$SRC_DIR/dist/pihole-FTL" "$PREFIX/bin/pihole-FTL"
install -m 0755 "$SRC_DIR/dist/php-cgi" "$PREFIX/bin/php-cgi"

# Config templates
[[ -f "$SRC_DIR/overlay/etc/pihole/pihole-FTL.conf" ]] && cp -n "$SRC_DIR/overlay/etc/pihole/pihole-FTL.conf" "$PREFIX/etc/pihole/pihole-FTL.conf" || true
[[ -f "$SRC_DIR/overlay/etc/lighttpd/pihole-admin.conf" ]] && sed "s|__PREFIX__|$PREFIX|g; s|__UI_PORT__|$UI_PORT|g" "$SRC_DIR/overlay/etc/lighttpd/pihole-admin.conf" > "$PREFIX/etc/lighttpd.pihole.conf"
if [[ -f "$SRC_DIR/overlay/etc/php.ini" ]]; then
  sed "s|__PREFIX__|$PREFIX|g" "$SRC_DIR/overlay/etc/php.ini" > "$PREFIX/etc/php.ini"
elif [[ -f "$SRC_DIR/dist/php.ini" ]]; then
  cp -n "$SRC_DIR/dist/php.ini" "$PREFIX/etc/php.ini"
fi
mkdir -p "$PREFIX/var/run/php-sessions" "$PREFIX/var/run/tmp"

# Admin UI assets (user must provide)
if [[ -d "$SRC_DIR/dist/adminlte" ]]; then
  cp -a "$SRC_DIR/dist/adminlte/." "$PREFIX/www/admin/"
  log "Installed AdminLTE assets"
else
  warn "dist/adminlte not found; web UI will not work until AdminLTE is placed in $PREFIX/www/admin"
fi

# Pi-hole scripts (user must provide / adapt)
if [[ -d "$SRC_DIR/dist/pihole-scripts" ]]; then
  cp -a "$SRC_DIR/dist/pihole-scripts/." "$PREFIX/scripts/"
  log "Installed pihole scripts"
else
  warn "dist/pihole-scripts not found; gravity/update scripts not installed"
fi

# Minimal pihole config
if [[ ! -f "$PREFIX/etc/pihole/setupVars.conf" ]]; then
  cat > "$PREFIX/etc/pihole/setupVars.conf" <<EOF
PIHOLE_INTERFACE=eth0
PIHOLE_DNS_1=1.1.1.1
PIHOLE_DNS_2=1.0.0.1
QUERY_LOGGING=true
INSTALL_WEB_SERVER=true
INSTALL_WEB_INTERFACE=true
LIGHTTPD_ENABLED=true
BLOCKING_ENABLED=true
WEBPASSWORD=
EOF
  log "Wrote default setupVars.conf (edit interface/DNS as needed)"
fi

# Compatibility symlink (only if /etc/pihole is not a real dir with foreign content)
if [[ ! -e /etc/pihole ]]; then
  ln -s "$PREFIX/etc/pihole" /etc/pihole
  log "Linked /etc/pihole -> $PREFIX/etc/pihole"
else
  warn "/etc/pihole already exists; leaving as-is (ensure it points to $PREFIX/etc/pihole if intended)"
fi

# initng service (best-effort template install)
if [[ -d /etc/initng ]]; then
  if [[ -f "$SRC_DIR/overlay/etc/initng/pihole-ftl.i" ]]; then
    sed "s|__PREFIX__|$PREFIX|g" "$SRC_DIR/overlay/etc/initng/pihole-ftl.i" > /etc/initng/pihole-ftl.i
    log "Installed initng service: /etc/initng/pihole-ftl.i"
    warn "initng wiring varies by firmware; you may need to enable the service manually and reboot."
  fi
else
  warn "/etc/initng not found; install a cron @reboot watchdog instead (see scripts/watchdog.sh)"
fi

# Helper launch scripts
install -m 0755 "$SRC_DIR/scripts/start-ftl.sh" "$PREFIX/bin/start-ftl.sh"
install -m 0755 "$SRC_DIR/scripts/stop-ftl.sh" "$PREFIX/bin/stop-ftl.sh"
install -m 0755 "$SRC_DIR/scripts/start-admin.sh" "$PREFIX/bin/start-admin.sh"
sed -i "s|__PREFIX__|$PREFIX|g; s|__DNS_PORT__|$DNS_PORT|g; s|__UI_PORT__|$UI_PORT|g" \
  "$PREFIX/bin/start-ftl.sh" "$PREFIX/bin/stop-ftl.sh" "$PREFIX/bin/start-admin.sh"

log "Install complete (files staged)."
cat <<EOF

Next steps (manual):
1. Edit $PREFIX/etc/pihole/setupVars.conf (PIHOLE_INTERFACE, upstream DNS).
2. Start FTL for testing on an alternate port first:
     DNS_PORT=5353 $PREFIX/bin/start-ftl.sh
   Then test: dig @127.0.0.1 -p 5353 example.com
3. Start admin UI (separate lighttpd instance on port $UI_PORT):
     $PREFIX/bin/start-admin.sh
   Open: http://<NAS_IP>:$UI_PORT/admin/
4. When confirmed, switch to DNS port 53 and wire into initng/cron.
EOF
