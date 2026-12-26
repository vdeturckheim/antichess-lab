#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"${CXX:-c++}" -std=c++23 -O3 verify.cpp -o "$tmp/check"
cp ./*.dag "$tmp/"
for id in 4 5 6; do
  xz -dc "$id.dag.xz" >"$tmp/$id.dag"
done
"$tmp/check" "$tmp" >"$tmp/data"
diff -u replay.csv "$tmp/data"
