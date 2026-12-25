#!/usr/bin/env bash
set -euo pipefail
dir=${1:-build/clock-study/tables}
src=bench/endgame-study
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for name in RKKvK RKKvN NKvKK NKvRK NKKvK NKKvR RKvKK; do
  hash=$(awk -v file="tables/$name.i16" '$2==file{print $1}' data/pawnless-4-raw.sha256)
  test "${#hash}" -eq 64
  if command -v sha256sum >/dev/null; then
    printf '%s  %s\n' "$hash" "$dir/$name.i16" | sha256sum -c -
  else
    printf '%s  %s\n' "$hash" "$dir/$name.i16" | shasum -a 256 -c -
  fi
done
"${CXX:-c++}" -O3 -std=c++20 -fopenmp "$src/rook.cpp" -o "$tmp/rook"
for name in NKKvRK RKKvNK; do
  "$tmp/rook" "$dir" "$name" "$tmp/$name-line.csv" "$tmp/$name-first.csv" >"$tmp/$name-summary.csv"
  for what in line first summary; do
    diff "$tmp/$name-$what.csv" "$src/results/$name-$what.csv"
  done
done
