#!/usr/bin/env bash
# Export and independently check the clock-88 Ba6 certificate.
set -euo pipefail
src=bench/tempo-next
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"${CXX:-c++}" -O3 -std=c++20 "$src/verify.cpp" -o "$tmp/verify"
if [[ $# -gt 0 ]];then
  "${CXX:-c++}" -O3 -std=c++20 -fopenmp "$src/late.cpp" -lzstd -o "$tmp/late"
  "$tmp/late" "$1" | cmp - <(gzip -dc "$src/late.dag.gz")
fi
result=$(gzip -dc "$src/late.dag.gz" | "$tmp/verify" '8/6N1/B7/8/8/7n/8/1k5K w - - 88 1' late)
test "$result" = win,96,102766,65206,168216
echo "$result"
