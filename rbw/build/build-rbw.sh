#!/usr/bin/env bash
set -euo pipefail

# Builds a Seagate Personal Cloud .rbw package.
# Bundles the official static-pie pihole-FTL ARMv7 binary (v6.9.1), which includes
# its own DNS server, CivetWeb web server and API, plus the official v6.6.2
# Admin Web UI assets from pi-hole/web (no PHP/lighttpd needed).

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RBW_DIR="$ROOT/rbw"
# By default, write the final .rbw to the repository root (same directory as this repo),
# not to build/out. Override with: OUT_DIR=/some/path bash rbw/build/build-rbw.sh
OUT_DIR="${OUT_DIR:-$ROOT}"

# Build staging on the native Linux filesystem (not /mnt/c) so permissions are real.
STAGE_BASE="${STAGE_BASE:-$HOME/.cache/pihole-seagate-personal-cloud-build}"
STAGE_DIR="$STAGE_BASE/rbw-stage"
CONTENT_TMP="$STAGE_BASE/content"

VERSION="$(python3 -c "import json; print(json.load(open('$RBW_DIR/package.json'))['version'])")"
ARCH="$(python3 -c "import json; print(json.load(open('$RBW_DIR/package.json'))['architecture'])")"
NAME="pihole-seagate-personal-cloud-${VERSION}-${ARCH}.rbw"

# Fetch/cached official ARMv7 pihole-FTL and Admin Web UI (SHA256-verified)
bash "$RBW_DIR/build/fetch-ftl.sh"
bash "$RBW_DIR/build/fetch-web.sh"

rm -rf "$STAGE_BASE"
mkdir -p "$STAGE_DIR" "$OUT_DIR" "$CONTENT_TMP"

# Build content.tar.gz
cp -a "$RBW_DIR/content/." "$CONTENT_TMP/"
mkdir -p "$CONTENT_TMP/opt/pihole/bin" "$CONTENT_TMP/opt/pihole/share" "$CONTENT_TMP/var/www/html"
cp "${FTL_CACHE_DIR:-$ROOT/build/work/ftl}/pihole-FTL-armv7" "$CONTENT_TMP/opt/pihole/bin/pihole-FTL"
cp "$CONTENT_TMP/etc/pihole/pihole.toml" "$CONTENT_TMP/opt/pihole/share/pihole.toml"
# FTL v6 serves the web UI from webserver.paths.webroot + webhome (/var/www/html/admin/)
cp -a "${WEB_CACHE_DIR:-$ROOT/build/work/web}/admin" "$CONTENT_TMP/var/www/html/admin"
# Gravity DB schema + pre-built database (official Pi-hole v6 schema + initial
# blocklist), used by post-install / rc.local
cp "$RBW_DIR/build/gravity-schema.sql" "$CONTENT_TMP/opt/pihole/share/gravity-schema.sql"
cp "$RBW_DIR/build/gravity.db" "$CONTENT_TMP/opt/pihole/share/gravity.db"

# Normalize permissions/ownership to match the Plex RBW layout (root/root, 755 dirs, 644 files)
find "$CONTENT_TMP" -type d -exec chmod 755 {} +
find "$CONTENT_TMP" -type f -exec chmod 644 {} +
chmod 755 "$CONTENT_TMP/etc/rc.local" "$CONTENT_TMP/opt/pihole/bin/pihole-FTL"

tar --owner=0 --group=0 --numeric-owner -C "$CONTENT_TMP" -czf "$STAGE_DIR/content.tar.gz" .

# Copy metadata
cp "$RBW_DIR/package-extra.json" "$STAGE_DIR/package-extra.json"
cp "$RBW_DIR/version" "$STAGE_DIR/version"
cp -a "$RBW_DIR/resources" "$STAGE_DIR/resources"
cp -a "$RBW_DIR/scripts" "$STAGE_DIR/scripts"

find "$STAGE_DIR/resources" "$STAGE_DIR/scripts" -type d -exec chmod 755 {} +
find "$STAGE_DIR/resources" "$STAGE_DIR/scripts" -type f -exec chmod 644 {} +
find "$STAGE_DIR/scripts" -type f -exec chmod 755 {} +
chmod 644 "$STAGE_DIR/package-extra.json" "$STAGE_DIR/version"

# Compute sha1 for content.tar.gz and render package.json
SHA1=$(sha1sum "$STAGE_DIR/content.tar.gz" | awk '{print $1}')
sed "s/__CONTENT_SHA1__/${SHA1}/g" "$RBW_DIR/package.json" > "$STAGE_DIR/package.json"
chmod 644 "$STAGE_DIR/package.json"

# Build rbw (outer tar), force root/root ownership
tar --owner=0 --group=0 --numeric-owner -C "$STAGE_DIR" -cf "$OUT_DIR/$NAME" \
  content.tar.gz package-extra.json package.json resources scripts version

echo "Built: $OUT_DIR/$NAME"
echo "SHA1(content.tar.gz)=$SHA1"
