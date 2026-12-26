#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
s=../../../bench/hard-search
d=$tmp
sed -e 's/enemy == bool(p.side)/enemy == !bool(p.side)/' \
    -e 's/if (p.side) {/if (!p.side) {/' \
    -e 's/p.side ? "win" : "loss"/p.side ? "loss" : "win"/' \
    -e 's/White terminal win/Black terminal win/g;s/Black move/White move/g' \
    "$s/check-dag.cpp" >"$d/check-dag.cpp"
for color in white black; do
  include=$s
  if [[ $color == white ]]; then include=$tmp; fi
  "${CXX:-c++}" -std=c++23 -O3 -I"$include" -I"$s" verify.cpp -o "$tmp/$color"
  "$tmp/$color" <"$color.list" >>"$tmp/results"
done
diff -u replay.csv "$tmp/results"
