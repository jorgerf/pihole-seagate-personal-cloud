#!/usr/bin/env bash
# Verifies that rbw/scripts/pre-remove leaves no data/config behind.
# Builds a minimal busybox chroot and runs the real script inside it.
# Requirements: Linux with user namespaces (unshare), chroot and busybox.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BASE="$(mktemp -d /tmp/pihole-pre-remove-test.XXXXXX)"
ROOT="$BASE/root"
trap 'rm -rf "$BASE"' EXIT

for cmd in busybox unshare chroot; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "missing required command: $cmd" >&2; exit 1; }
done

mkdir -p "$ROOT"/bin "$ROOT"/lib "$ROOT"/lib64 "$ROOT"/proc "$ROOT"/dev "$ROOT"/run \
         "$ROOT"/etc/pihole/config_backups \
         "$ROOT"/data/pihole/etc/pihole \
         "$ROOT"/data/pihole/var/log \
         "$ROOT"/data/pihole/var/run/tmp \
         "$ROOT"/data/pihole/var/run/php-sessions \
         "$ROOT"/scripts

cp "$(command -v busybox)" "$ROOT/bin/busybox"
# A regular file is enough: the chroot only redirects output to /dev/null.
touch "$ROOT/dev/null"
ldd "$(command -v busybox)" 2>/dev/null | grep -o '/[^ ]*' | while read -r lib; do
  mkdir -p "$ROOT$(dirname "$lib")"
  cp -L "$lib" "$ROOT$lib"
done || true
for applet in sh ls cat rm mkdir sleep kill ps touch chmod echo grep find; do
  ln -sf busybox "$ROOT/bin/$applet"
done

cp "$REPO/rbw/scripts/pre-remove" "$ROOT/scripts/pre-remove"

# Stub of /etc/rc.local: the real one re-creates its directories even on stop.
cat > "$ROOT/etc/rc.local" <<'EOF'
#!/bin/sh
echo "rc.local $1" >> /data/pihole/var/log/app.log
mkdir -p /data/pihole/var/run/tmp /data/pihole/var/log /data/pihole/etc/pihole /etc/pihole
exit 0
EOF
chmod +x "$ROOT/etc/rc.local"

# Representative runtime artifacts
touch "$ROOT/data/pihole/etc/pihole/gravity.db" \
      "$ROOT/data/pihole/etc/pihole/gravity.db-wal" \
      "$ROOT/data/pihole/etc/pihole/gravity.db-shm" \
      "$ROOT/data/pihole/etc/pihole/pihole-FTL.db" \
      "$ROOT/data/pihole/etc/pihole/macvendor.db" \
      "$ROOT/data/pihole/var/log/FTL.log" \
      "$ROOT/data/pihole/var/log/FTL-stdout.log" \
      "$ROOT/data/pihole/var/log/pihole.log" \
      "$ROOT/data/pihole/var/log/webserver.log" \
      "$ROOT/data/pihole/var/log/app.log" \
      "$ROOT/data/pihole/var/run/pihole-FTL.pid" \
      "$ROOT/data/pihole/var/run/tmp/pihole-tmp.db" \
      "$ROOT/data/pihole/var/run/php-sessions/sess1" \
      "$ROOT/etc/pihole/pihole.toml" \
      "$ROOT/etc/pihole/pihole.toml.broken" \
      "$ROOT/etc/pihole/versions" \
      "$ROOT/etc/pihole/config_backups/backup1" \
      "$ROOT/etc/pihole/other-leftover" \
      "$ROOT/run/pihole-FTL.pid" \
      "$ROOT/run/pihole-FTL.port"

unshare -rm chroot "$ROOT" /bin/sh /scripts/pre-remove

LEFTOVERS="$(find "$ROOT/data/pihole" "$ROOT/etc/pihole" "$ROOT/run" -mindepth 1 2>/dev/null || true)"
if [ -n "$LEFTOVERS" ]; then
  echo "FAIL: pre-remove left files behind:" >&2
  echo "$LEFTOVERS" >&2
  exit 1
fi
echo "PASS: pre-remove leaves no data/config behind"
