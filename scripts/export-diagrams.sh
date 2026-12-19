#!/usr/bin/env bash
# export-diagrams.sh - export every design/diagrams/*.drawio to SVG and PNG with the draw.io CLI.
# The .drawio XML is the source of truth (decisions P2); never edit the exports.
#   scripts/export-diagrams.sh          export all (needs draw.io desktop)
#   scripts/export-diagrams.sh --check  exit 1 if any .drawio has no current export (no draw.io needed; CI)
# "Current" means export/<name>.sha1 holds the SHA-1 of the .drawio it was made from.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=design/diagrams
OUT=$SRC/export
DRAWIO="${DRAWIO:-/Applications/draw.io.app/Contents/MacOS/draw.io}"
hash() { shasum -a 1 "$1" | cut -d' ' -f1; }
shopt -s nullglob
files=("$SRC"/*.drawio)
[ ${#files[@]} -gt 0 ] || { echo "no $SRC/*.drawio"; exit 1; }

if [ "${1:-}" = "--check" ]; then
  bad=0
  for f in "${files[@]}"; do
    n="$(basename "$f" .drawio)"
    for ext in svg png; do [ -f "$OUT/$n.$ext" ] || { echo "missing $OUT/$n.$ext"; bad=1; }; done
    if [ ! -f "$OUT/$n.sha1" ] || [ "$(cat "$OUT/$n.sha1")" != "$(hash "$f")" ]; then
      echo "stale export: $f changed since its last export (run scripts/export-diagrams.sh)"; bad=1
    fi
    if grep -q '<diagram[^>]*>[^<[:space:]]' "$f"; then echo "compressed diagram XML in $f (save uncompressed)"; bad=1; fi
  done
  [ $bad -eq 0 ] && echo "diagrams: ${#files[@]} exports current"
  exit $bad
fi

[ -x "$DRAWIO" ] || { echo "draw.io CLI not found at $DRAWIO (set DRAWIO=...)"; exit 1; }
mkdir -p "$OUT"
for f in "${files[@]}"; do
  n="$(basename "$f" .drawio)"
  "$DRAWIO" -x -f svg -b 10 -o "$OUT/$n.svg" "$f" >/dev/null 2>&1
  "$DRAWIO" -x -f png -b 10 -s 2 -o "$OUT/$n.png" "$f" >/dev/null 2>&1
  [ -s "$OUT/$n.svg" ] && [ -s "$OUT/$n.png" ] || { echo "export failed: $f"; exit 1; }
  hash "$f" > "$OUT/$n.sha1"
  echo "exported $n (svg, png)"
done
