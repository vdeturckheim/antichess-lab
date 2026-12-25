#!/usr/bin/env bash
set -euo pipefail
m=bench/minimum
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tar -C "$tmp" -xzf "$m/proofs.tar.gz"
while IFS=$'\t' read -r budget key fen;do
  printf '%s,%s,' "$key" "$budget"
  build/replay "$fen" "$tmp/$key.json"
done <"$m/input.tsv" | LC_ALL=C sort >"$tmp/actual"
awk -F, 'NR>1{print $1","$2",win,"$3}' "$m/results.csv" |cmp - "$tmp/actual"
wc -l <"$tmp/actual"
