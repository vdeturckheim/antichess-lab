#!/usr/bin/env bash
set -euo pipefail
dir=${1:-build/clock-study/tables}
src=bench/endgame-study
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for name in NNNvN NNNvK NNvNK; do
  hash=$(awk -v file="tables/$name.i16" '$2==file{print $1}' data/pawnless-4-raw.sha256)
  test "${#hash}" -eq 64
  if command -v sha256sum >/dev/null; then
    printf '%s  %s\n' "$hash" "$dir/$name.i16" | sha256sum -c -
  else
    printf '%s  %s\n' "$hash" "$dir/$name.i16" | shasum -a 256 -c -
  fi
done
"${CXX:-c++}" -O3 -std=c++20 -fopenmp "$src/ties.cpp" -o "$tmp/ties"
"$tmp/ties" "$dir" "$tmp" --verify >"$tmp/ties.csv"
for name in ties ties-choice ties-line; do
  diff "$tmp/$name.csv" "$src/results/$name.csv"
done
