#!/usr/bin/env bash
set -euo pipefail
suite=$1
input=$2
out=bench/frontier/results/$suite
d=build/frontier/$suite
mkdir -p "$out"
cp "$d/"{results,trials}.csv "$out/"
cp "$input" "$out/input.tsv"
awk -F, 'NR>1 && $2!="unknown"{print $1".json"}' "$out/results.csv" > "$d/manifest"
COPYFILE_DISABLE=1 tar -C "$d" -czf "$out/proofs.tar.gz" -T "$d/manifest"
