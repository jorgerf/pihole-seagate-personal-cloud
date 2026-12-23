#!/usr/bin/env bash
set -euo pipefail

# Builds a Seagate Personal Cloud .rbw package.
# The package contains the app skeleton only; you must supply target-compatible binaries
# (pihole-FTL, php-cgi) for ARMv7 + glibc 2.15 and place them into the app after install,
# or include them in rbw/content/opt/pihole/bin before building.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RBW_DIR="$ROOT/rbw"
# By default, write the final .rbw to the repository root (same directory as this repo),
# not to build/out. Override with: OUT_DIR=/some/path bash rbw/build/build-rbw.sh
OUT_DIR="${OUT_DIR:-$ROOT}"
STAGE_DIR="$ROOT/build/work/rbw-stage"

VERSION="$(python3 -c "import json; print(json.load(open('$RBW_DIR/package.json'))['version'])")"
ARCH="$(python3 -c "import json; print(json.load(open('$RBW_DIR/package.json'))['architecture'])")"
NAME="pihole-seagate-personal-cloud-${VERSION}-${ARCH}.rbw"

rm -rf "$STAGE_DIR"
mkdir -p "$STAGE_DIR" "$OUT_DIR"

# Build content.tar.gz
CONTENT_TMP="$ROOT/build/work/content"
rm -rf "$CONTENT_TMP"
mkdir -p "$CONTENT_TMP"
cp -a "$RBW_DIR/content/." "$CONTENT_TMP/"

# Include helper templates into app data defaults (optional)
mkdir -p "$CONTENT_TMP/opt/pihole/share"
cp -a "$ROOT/overlay" "$CONTENT_TMP/opt/pihole/share/overlay" 2>/dev/null || true
cp -a "$ROOT/docs" "$CONTENT_TMP/opt/pihole/share/docs" 2>/dev/null || true

tar -C "$CONTENT_TMP" -czf "$STAGE_DIR/content.tar.gz" .

# Copy metadata
cp "$RBW_DIR/package-extra.json" "$STAGE_DIR/package-extra.json"
cp "$RBW_DIR/version" "$STAGE_DIR/version"
cp -a "$RBW_DIR/resources" "$STAGE_DIR/resources"
cp -a "$RBW_DIR/scripts" "$STAGE_DIR/scripts"

# Compute sha1 for content.tar.gz and render package.json
SHA1=$(sha1sum "$STAGE_DIR/content.tar.gz" | awk '{print $1}')
sed "s/__CONTENT_SHA1__/${SHA1}/g" "$RBW_DIR/package.json" > "$STAGE_DIR/package.json"

# Build rbw (outer tar)
tar -C "$STAGE_DIR" -cf "$OUT_DIR/$NAME" content.tar.gz package-extra.json package.json resources scripts version

echo "Built: $OUT_DIR/$NAME"
echo "SHA1(content.tar.gz)=$SHA1"
