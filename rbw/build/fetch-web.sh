#!/usr/bin/env bash
# Fetch the pinned official Pi-hole Admin Web UI assets (v6.6.2).
# FTL v6 serves the web files from disk (webserver.paths.webroot + webhome),
# so the *.lp Lua pages, JS/CSS, images and vendor assets must be installed
# into /var/www/html/admin inside the app chroot.
# Upstream: https://github.com/pi-hole/web/releases/tag/v6.6.2
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CACHE_DIR="${WEB_CACHE_DIR:-$ROOT/build/work/web}"
WEB_VERSION="${WEB_VERSION:-v6.6.2}"
ARCHIVE="$CACHE_DIR/web-${WEB_VERSION}.tar.gz"
TARGET_DIR="${WEB_TARGET_DIR:-$CACHE_DIR/admin}"
URL="https://github.com/pi-hole/web/archive/refs/tags/${WEB_VERSION}.tar.gz"
EXPECTED_SHA256="5efa8fbefe5bcb88b0d96a1c713088ff111e4e201a9184d55ef673b34675973e"

if [[ -f "$ARCHIVE" ]] && sha256sum "$ARCHIVE" | grep -qi "^${EXPECTED_SHA256}"; then
  echo "Web UI archive cached: $ARCHIVE"
else
  mkdir -p "$CACHE_DIR"
  echo "==> Downloading $URL"
  if command -v curl >/dev/null 2>&1; then
    curl -fL --retry 3 -o "$ARCHIVE" "$URL"
  else
    wget -q -O "$ARCHIVE" "$URL"
  fi
  ACTUAL="$(sha256sum "$ARCHIVE" | awk '{print $1}')"
  if [[ "$ACTUAL" != "$EXPECTED_SHA256" ]]; then
    echo "SHA256 mismatch for web-${WEB_VERSION}.tar.gz (expected $EXPECTED_SHA256, got $ACTUAL)" >&2
    exit 1
  fi
  echo "Verified SHA256: $ACTUAL"
fi

if [[ -f "$TARGET_DIR/index.lp" ]]; then
  echo "Web UI ready: $TARGET_DIR"
  exit 0
fi

rm -rf "$TARGET_DIR"
mkdir -p "$TARGET_DIR"
tar -xzf "$ARCHIVE" -C "$TARGET_DIR" --strip-components=1 \
  --wildcards \
  "web-6.6.2/*.lp" \
  "web-6.6.2/img" \
  "web-6.6.2/scripts" \
  "web-6.6.2/style" \
  "web-6.6.2/vendor" \
  "web-6.6.2/LICENSE"

echo "Web UI extracted: $TARGET_DIR ($(find "$TARGET_DIR" -type f | wc -l) files)"
