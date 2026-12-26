#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '18p;31p;32p' "$d/qc4.tsv" >"$d/qc4b.tsv"
"$d/expand" <"$d/qc4b.tsv" >"$d/qc5.tsv"
"$d/expand" <"$d/qc5.tsv" |awk -F'\t' '!seen[$2]++' >"$d/qc6.tsv"
export COMPACT=$d/four-wide
BLACK_DEPTH=100 TARGET_COLOR=black bash bench/frontier/deep.sh qc4b 280000000 3 3 1 "$d/qc4b.tsv" &
pid=$!
TARGET_COLOR=white bash bench/frontier/deep.sh qc5 50000000 10 8 2 "$d/qc5.tsv"
TARGET_COLOR=black bash bench/frontier/deep.sh qc6 12000000 10 8 2 "$d/qc6.tsv"
wait "$pid"
