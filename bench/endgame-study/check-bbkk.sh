#!/usr/bin/env bash
# Recompute all White first-capture spans and optionally check every placement.
set -euo pipefail
dir=${1:-build/clock-study/tables}
src=bench/endgame-study
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for name in BKKvK BBKvK; do
  hash=$(awk -v f="tables/$name.i16" '$2==f{print $1}' data/pawnless-4-raw.sha256)
  test "${#hash}" -eq 64
  if command -v sha256sum >/dev/null; then
    printf '%s  %s\n' "$hash" "$dir/$name.i16" | sha256sum -c -
  else
    printf '%s  %s\n' "$hash" "$dir/$name.i16" | shasum -a 256 -c -
  fi
done
flags=(-std=c++20 -O3)
args=("$dir" "$tmp/bbkk.csv" "$tmp/bbkk-line.csv")
if [[ ${2:-} == --verify ]]; then
  flags+=(-fopenmp)
  args+=(--verify)
fi
"${CXX:-c++}" "${flags[@]}" "$src/bbkk.cpp" -o "$tmp/bbkk"
"$tmp/bbkk" "${args[@]}" >"$tmp/bbkk-levels.csv"
for name in bbkk bbkk-line bbkk-levels; do
  diff "$tmp/$name.csv" "$src/results/$name.csv"
done
