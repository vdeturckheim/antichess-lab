#!/usr/bin/env bash
set -euo pipefail
d=bench/frontier/results/$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tar -xzf "$d/proofs.tar.gz" -C "$tmp"
awk -F, 'NR>1 && $2!="unknown"{print $1","$2","$4}' "$d/results.csv" >"$tmp/expected"
while IFS=, read -r key result size;do
  fen=$(awk -F '\t' -v k="$key" '$1==k{print $2}' "$d/input.tsv")
  test -n "$fen"
  printf '%s,' "$key"
  build/replay "$fen" "$tmp/$key.json"
done <"$tmp/expected" >"$tmp/actual"
cmp "$tmp/actual" "$tmp/expected"
wc -l <"$tmp/actual"
