#!/usr/bin/env bash
# Run from the repository root with four unpacked Atlas 2 raw tables.
set -euo pipefail
dir=${1:-build/clock-study/tables}
src=bench/endgame-study
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for name in BKKvK NBKvK NKKvK RQKvK; do
  hash=$(awk -v file="tables/$name.i16" '$2==file{print $1}' data/pawnless-4-raw.sha256)
  test -n "$hash"
  if command -v sha256sum >/dev/null; then
    printf '%s  %s\n' "$hash" "$dir/$name.i16" | sha256sum -c -
  else
    printf '%s  %s\n' "$hash" "$dir/$name.i16" | shasum -a 256 -c -
  fi
done
for name in puzzle witness; do
  "${CXX:-c++}" -std=c++20 -O3 "$src/$name.cpp" -o "$tmp/$name"
done
"$tmp/puzzle" "$dir" | diff - "$src/puzzle.csv"
"$tmp/witness" "$dir/RQKvK.i16" | diff - "$src/witness.csv"
echo 'All CPU puzzle checks passed.'
