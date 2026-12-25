#!/usr/bin/env bash
# Check every shipped strategy against its public unknown FEN.
set -euo pipefail
cd "$(dirname "$0")/../../.."
s=bench/seven
d=build/certs7
mkdir -p "$d"
"${CXX:-c++}" -std=c++20 -O3 tests/replay.cpp -o "$d/replay"
"${CXX:-c++}" -std=c++20 -O3 "$s/certs/check.cpp" -o "$d/check"
tmp=$(mktemp -d "$d/test.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
shopt -s nullglob
files=("$s"/proofs/*.json.gz "$s"/proofs/*.dag.gz)
(( ${#files[@]} > 0 ))
for file in "${files[@]}"; do
  name=${file##*/}
  pair=${name%%.*}
  n=6
  if [[ $pair == 8-* ]]; then
    n=7
    pair=${pair#8-}
  fi
  [[ $pair =~ ^[NBRQK]{2}$ ]]
  a=${pair:0:1}
  mat=$a$a$a$a$a$a
  if [[ $n == 7 ]]; then mat=$mat$a; fi
  mat=${mat}v${pair:1}
  samples=$s/public.tsv
  if [[ $n == 7 ]];then samples=$s/eight.tsv;fi
  fen=$(awk -F '\t' -v m="$mat" '$1==m && $3=="unknown" {print $2}' "$samples")
  [[ -n "$fen" && $fen != *$'\n'* ]]
  gzip -dc "$file" > "$tmp/proof"
  printf '%s ' "$name"
  if [[ $name == *.json.gz ]]; then
    "$d/replay" "$fen" "$tmp/proof"
  else
    "$d/check" "$fen" "$tmp/proof"
  fi
done
