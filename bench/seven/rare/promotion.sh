#!/usr/bin/env bash
set -euo pipefail
d=build/rare/promotion
mkdir -p "$d"
for type in N B R Q; do
 tmp=$(mktemp -d "$d/stage.XXXXXXXX")
 zstd -dq --output-dir-flat "$tmp" build/seven/{data,large}/R"$type"/*.i16.zst
 (cd "$tmp";for kind in data large;do sha256sum -c --status ../../../seven/$kind/R"$type".sha256;done)
 fen="7R/7R/3R2RR/7R/4R3/8/8/2${type,,}5 w - - 0 1"
 build/seven/export "$tmp" "$fen" dag >"$d/$type.dag" 2>"$d/$type.log"
 build/seven/check "$fen" "$d/$type.dag" >"$d/$type.checked"
 gzip -nc "$d/$type.dag" >"$d/$type.dag.gz"
 cat "$d/$type.log" "$d/$type.checked"
 rm "$tmp"/*.i16
 rmdir "$tmp"
done
