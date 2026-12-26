#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '2p;5p;9p;16p;21p' "$d/ep9.tsv" |"$d/expand" >"$d/ep10.tsv"
"$d/expand" <"$d/ep10.tsv" |awk -F'\t' '!seen[$2]++' >"$d/ep11.tsv"
export COMPACT=$d/four-wide
BLACK_DEPTH=110 TARGET_COLOR=black bash bench/frontier/deep.sh ep10 68000000 14 5 2 "$d/ep10.tsv"
BLACK_DEPTH=110 TARGET_COLOR=white bash bench/frontier/deep.sh ep11 10000000 14 5 2 "$d/ep11.tsv"
