#!/usr/bin/env bash
# Fetch the pinned official pihole-FTL ARMv7 binary (v6.9.1, static-pie).
# Upstream: https://github.com/pi-hole/FTL/releases/tag/v6.9.1
# Verified with SHA256 published by upstream in pihole-FTL-armv7.sha1.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CACHE_DIR="${FTL_CACHE_DIR:-$ROOT/build/work/ftl}"
FTL_VERSION="${FTL_VERSION:-v6.9.1}"
FTL_FILE="pihole-FTL-armv7"
URL="https://github.com/pi-hole/FTL/releases/download/${FTL_VERSION}/${FTL_FILE}"
EXPECTED_SHA256="8f904043285c9efb0cea27dc25ed8434fe403df308c46c535b32f88207d958e0"
OUT="$CACHE_DIR/$FTL_FILE"

if [[ -f "$OUT" ]] && sha256sum "$OUT" | grep -qi "^${EXPECTED_SHA256}"; then
  echo "FTL cached: $OUT"
  exit 0
fi

mkdir -p "$CACHE_DIR"
echo "==> Downloading $URL"
if command -v curl >/dev/null 2>&1; then
  curl -fL --retry 3 -o "$OUT" "$URL"
else
  wget -q -O "$OUT" "$URL"
fi

ACTUAL="$(sha256sum "$OUT" | awk '{print $1}')"
if [[ "$ACTUAL" != "$EXPECTED_SHA256" ]]; then
  echo "SHA256 mismatch for $FTL_FILE (expected $EXPECTED_SHA256, got $ACTUAL)" >&2
  exit 1
fi

chmod 755 "$OUT"
echo "Verified SHA256: $ACTUAL"
echo "FTL ready: $OUT"
