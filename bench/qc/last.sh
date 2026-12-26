#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '22p;46p;47p;82p;84p' "$d/qc6.tsv" |"$d/expand" >"$d/qc7.tsv"
"$d/expand" <"$d/qc7.tsv" |awk -F'\t' '!seen[$2]++' >"$d/qc8.tsv"
export COMPACT=$d/four-wide
BLACK_DEPTH=110 TARGET_COLOR=white bash bench/frontier/deep.sh qc7 42000000 14 5 2 "$d/qc7.tsv"
BLACK_DEPTH=110 TARGET_COLOR=black bash bench/frontier/deep.sh qc8 14000000 14 8 2 "$d/qc8.tsv"
