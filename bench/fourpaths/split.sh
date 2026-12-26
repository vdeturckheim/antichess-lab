#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
export COMPACT=$d/four-wide
sed -n '617p;622p;1176p' "$d/full.tsv" >"$d/goal3.tsv"
TARGET_COLOR=black BLACK_DEPTH=5 bash bench/frontier/deep.sh goal3 80000000 3 2 1 "$d/goal3.tsv"
TARGET_COLOR=black bash bench/frontier/deep.sh goal3b 80000000 3 2 1 "$d/goal3.tsv"
sed -n '1176p' "$d/full.tsv" |"$d/expand" |"$d/expand" >"$d/force2.tsv"
TARGET_COLOR=black bash bench/frontier/deep.sh force2 35000000 4 8 2 "$d/force2.tsv"
sed -n '1p;3p;8p;9p;10p' "$d/force2.tsv" |"$d/expand" |awk -F'\t' '!seen[$2]++' >"$d/force3.tsv"
"$d/expand" <"$d/force3.tsv" |awk -F'\t' '!seen[$2]++' >"$d/force4.tsv"
TARGET_COLOR=white bash bench/frontier/deep.sh force3 24000000 4 8 2 "$d/force3.tsv"
TARGET_COLOR=black bash bench/frontier/deep.sh force4 3000000 4 8 2 "$d/force4.tsv"
