#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '1p;5p;7p;9p;11p;12p' "$d/ep11.tsv" |"$d/expand" >"$d/ep12.tsv"
"$d/expand" <"$d/ep12.tsv" |awk -F'\t' '!seen[$2]++' >"$d/ep13.tsv"
export COMPACT=$d/four-wide
BLACK_DEPTH=105 TARGET_COLOR=black bash bench/frontier/deep.sh ep12 80000000 13 8 2 "$d/ep12.tsv"
BLACK_DEPTH=105 TARGET_COLOR=white bash bench/frontier/deep.sh ep13 8500000 15 8 2 "$d/ep13.tsv"
