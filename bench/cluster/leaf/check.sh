#!/usr/bin/env bash
set -euo pipefail
p=bench/cluster/leaf
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
g++ -O2 -std=c++20 tests/replay.cpp -o "$tmp/replay"
gzip -dc "$p"/samples/?-examples.tsv.gz >"$tmp/examples"
gzip -dc "$p"/samples/?-fixture.tsv.gz >"$tmp/inputs"
awk -F'\t' 'NR==FNR{fen[$1]=$2;next}NF!=3||seen[$1]++||fen[$1]!=$2{exit 1}' "$tmp/inputs" "$tmp/examples"
while IFS=$'\t' read -r key fen json;do
    printf '%s\n' "$json" >"$tmp/tree"
    "$tmp/replay" "$fen" "$tmp/tree" >/dev/null
done <"$tmp/examples"
wc -l <"$tmp/examples"
