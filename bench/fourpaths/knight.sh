#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '15p;17p' "$d/ep7.tsv" |"$d/expand" >"$d/ep8.tsv"
"$d/expand" <"$d/ep8.tsv" >"$d/ep9.tsv"
export COMPACT=$d/four-wide
BLACK_DEPTH=110 TARGET_COLOR=white bash bench/frontier/deep.sh ep9 105000000 12 4 1 "$d/ep9.tsv"
