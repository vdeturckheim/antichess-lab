#!/usr/bin/env bash
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sed -e 's/enemy == bool(p.side)/enemy == !bool(p.side)/' \
    -e 's/if (p.side) {/if (!p.side) {/' \
    -e 's/p.side ? "win" : "loss"/p.side ? "loss" : "win"/' \
    -e 's/White terminal win/Black terminal win/g;s/Black move/White move/g' \
    bench/hard-search/check-dag.cpp >"$tmp/white.cpp"
c++ -std=c++23 -O3 -Ibench/hard-search -I"$tmp" "$p/verify.cpp" -o "$tmp/verify"
"$tmp/verify" "$p/dags" >"$tmp/results"
cmp "$tmp/results" "$p/results.csv"
