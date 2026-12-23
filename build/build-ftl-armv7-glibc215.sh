#!/usr/bin/env bash
set -euo pipefail

# Build scaffold for pihole-FTL targeting Seagate Personal Cloud
# Target: armv7l, glibc 2.15 (Marvell Armada 370)
#
# This script is intended to run on Linux (WSL2 Ubuntu recommended).
# It DOES NOT guarantee a glibc-2.15-compatible binary unless you provide
# a matching cross toolchain/sysroot (see docs/ARCHITECTURE.md).

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_DIR="${ROOT_DIR}/build/work"
OUT_DIR="${ROOT_DIR}/build/out"
DIST_DIR="${ROOT_DIR}/dist"

FTL_REPO="${FTL_REPO:-https://github.com/pi-hole/FTL.git}"
FTL_REF="${FTL_REF:-master}"   # pin to a known tag/commit for reproducibility

# Toolchain (override these)
: "${CROSS_TRIPLE:=arm-linux-gnueabihf}"
: "${CC:=${CROSS_TRIPLE}-gcc}"
: "${CXX:=${CROSS_TRIPLE}-g++}"

mkdir -p "$WORK_DIR" "$OUT_DIR" "$DIST_DIR"

need_cmd() { command -v "$1" >/dev/null 2>&1 || { echo "Missing required command: $1" >&2; exit 1; }; }

need_cmd git
need_cmd cmake
need_cmd make

if ! command -v "$CC" >/dev/null 2>&1; then
  cat >&2 <<EOF
Cross compiler not found: $CC

You need an ARMv7 toolchain compatible with glibc 2.15.
Options:
  - Provide a crosstool-ng toolchain targeting arm-linux-gnueabihf with glibc 2.15
  - Use an old Linaro/embedded toolchain matching that glibc

Then re-run:
  CROSS_TRIPLE=arm-linux-gnueabihf CC=... CXX=... $0
EOF
  exit 2
fi

echo "==> Cloning/updating FTL"
if [[ ! -d "$WORK_DIR/FTL/.git" ]]; then
  git clone --depth 1 --branch "$FTL_REF" "$FTL_REPO" "$WORK_DIR/FTL"
else
  git -C "$WORK_DIR/FTL" fetch --depth 1 origin "$FTL_REF"
  git -C "$WORK_DIR/FTL" checkout -f FETCH_HEAD
fi

cd "$WORK_DIR/FTL"
git submodule update --init --recursive

echo "==> Configuring"
rm -rf "$WORK_DIR/ftl-build"
cmake -S . -B "$WORK_DIR/ftl-build" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_SYSTEM_NAME=Linux \
  -DCMAKE_SYSTEM_PROCESSOR=armv7l \
  -DCMAKE_C_COMPILER="$CC" \
  -DCMAKE_CXX_COMPILER="$CXX" \
  -DSTATIC=OFF

echo "==> Building"
cmake --build "$WORK_DIR/ftl-build" -j"$(nproc)"

echo "==> Collecting artifact"
FTL_BIN="$WORK_DIR/ftl-build/pihole-FTL"
if [[ ! -f "$FTL_BIN" ]]; then
  # some build layouts place the binary differently
  FTL_BIN="$(find "$WORK_DIR/ftl-build" -maxdepth 2 -type f -name 'pihole-FTL' | head -n1 || true)"
fi
[[ -n "$FTL_BIN" && -f "$FTL_BIN" ]] || { echo "pihole-FTL binary not found after build" >&2; exit 3; }

cp "$FTL_BIN" "$OUT_DIR/pihole-FTL"
cp "$FTL_BIN" "$DIST_DIR/pihole-FTL"
chmod +x "$DIST_DIR/pihole-FTL"

echo "==> Done"
echo "Artifact: $DIST_DIR/pihole-FTL"
echo "Verify glibc requirements (on Linux):"
echo "  arm-linux-gnueabihf-readelf -V dist/pihole-FTL | grep -o 'GLIBC_[0-9.]*' | sort -V | tail"
