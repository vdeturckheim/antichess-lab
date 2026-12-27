#!/usr/bin/env bash
# Run from the repository root.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
g++ -std=c++20 -O2 tests/replay.cpp -o "$tmp/replay"
gzip -dc bench/c4gpu/early/retries/wins.tsv.gz >"$tmp/wins"
awk -F '\t' 'NF!=4 || seen[$3]++ {exit 1}END{if(NR!=53)exit 1}' "$tmp/wins"
n=0
while IFS=$'\t' read -r nodes key fen proof;do
  printf '%s\n' "$proof" >"$tmp/tree"
  test "$("$tmp/replay" "$fen" "$tmp/tree")" = "win,$nodes"
  n=$((n+1))
done <"$tmp/wins"
echo "$n distinct local wins replayed"
