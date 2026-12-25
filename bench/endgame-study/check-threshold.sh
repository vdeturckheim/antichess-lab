#!/usr/bin/env bash
set -euo pipefail
dir=${1:-build/clock-study/tables}
src=bench/endgame-study
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for name in NBKvK NKKvK NKKvR RKvKK NKvRK; do
  hash=$(awk -v file="tables/$name.i16" '$2==file{print $1}' data/pawnless-4-raw.sha256)
  test "${#hash}" -eq 64
  if command -v sha256sum >/dev/null; then
    printf '%s  %s\n' "$hash" "$dir/$name.i16" | sha256sum -c -
  else
    printf '%s  %s\n' "$hash" "$dir/$name.i16" | shasum -a 256 -c -
  fi
done
"${CXX:-c++}" -O3 -std=c++20 "$src/threshold.cpp" -o "$tmp/threshold"
"$tmp/threshold" "$dir/NBKvK.i16" "$tmp" >"$tmp/threshold.csv"
for name in threshold threshold-first threshold-lifts; do
  diff "$tmp/$name.csv" "$src/results/$name.csv"
done
"${CXX:-c++}" -O3 -std=c++20 -fopenmp "$src/envelope.cpp" -o "$tmp/envelope"
"$tmp/envelope" "$dir" "$tmp/policy-first.csv" "$tmp/policies.csv" >"$tmp/envelope.csv"
diff "$tmp/envelope.csv" "$src/results/envelope.csv"
diff "$tmp/policy-first.csv" "$src/results/policy-first.csv"
diff "$tmp/policies.csv" "$src/results/policies.csv"
