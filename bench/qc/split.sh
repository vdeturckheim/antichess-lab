#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '1p;2p;3p;5p;10p' "$d/qc2.tsv"|"$d/expand" >"$d/qc3.tsv"
"$d/expand" <"$d/qc3.tsv" |awk -F'\t' '!seen[$2]++' >"$d/qc4.tsv"
export COMPACT=$d/four-wide
TARGET_COLOR=white bash bench/frontier/deep.sh qc3 45000000 14 8 2 "$d/qc3.tsv"
TARGET_COLOR=black bash bench/frontier/deep.sh qc4 12000000 14 8 2 "$d/qc4.tsv"
