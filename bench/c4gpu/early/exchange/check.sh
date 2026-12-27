#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
g++ -std=c++20 -O2 tests/replay.cpp -o "$tmp/replay"
gzip -dc bench/c4gpu/early/exchange/*.parents.gz >"$tmp/data"
awk -F '\t' 'NF!=4{exit 1}{a[$3]++}END{print NR,"paths",length(a),"FENs";if(NR!=18)exit 1}' "$tmp/data"
while IFS=$'\t' read -r n key fen tree;do
  printf '%s\n' "$tree" >"$tmp/proof"
  result=$("$tmp/replay" "$fen" "$tmp/proof")
  test "${result#*,}" = "$n"
  echo "${result%,*} $fen"
done <"$tmp/data"
