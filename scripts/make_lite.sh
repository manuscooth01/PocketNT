#!/usr/bin/env bash
# Builds the lite Windows image the app can download (see docs/windows-image.md):
# Microsoft's Spanish Windows 11 ARM64 image, reduced to what pntsetup installs.
# Needs: curl, a C++ compiler for pntsetup, wimlib, and about 14 GB free.
# The compression below is slow (LZMS); the result is what the release carries.
set -euo pipefail
cd "$(dirname "$0")/.."

URL="http://dl.delivery.mp.microsoft.com/filestreamingservice/files/c28d1a93-6df8-48e5-b904-a8d0d7d6aa4f/26300.10251.261209-2346.26h2_ge_release_svc_refresh_CLIENTCONSUMER_RET_A64FRE_es-es.esd"
SHA256="ac16534403a3ffd83823090d0eed03b4f7db6ee8ea6d0fe9c90bb344603a97ac"
OUT="Win11-26H2-ARM64-PocketNT-lite.esd"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

curl -C - -o "$WORK/win11.esd" "$URL"
echo "$SHA256  $WORK/win11.esd" | sha256sum -c -

g++ -std=c++20 -O1 -Isetup setup/*.cpp -o "$WORK/pntsetup"
"$WORK/pntsetup" list "$WORK/win11.esd"   # Professional is index 6 in this file
"$WORK/pntsetup" install "$WORK/win11.esd" 6 "$WORK/rootfs"   # no --edge: about 1 GB saved

test -e "$WORK/rootfs/Windows/System32/xtajit64.dll"   # Prism comes with this Windows

wimlib-imagex capture "$WORK/rootfs" "$OUT" "Windows 11 Pro" \
  "Windows 11 26H2 ARM64 build 26300 es-ES, recortado a lo que instala PocketNT (con Prism, sin Edge)" \
  --compress=LZMS --chunk-size=128K --solid --threads="$(nproc)" --check
wimlib-imagex info "$OUT" 1 --image-property DISPLAYNAME="Windows 11 Pro (PocketNT lite)"
wimlib-imagex verify "$OUT"
"$WORK/pntsetup" list "$OUT"
sha256sum "$OUT"
