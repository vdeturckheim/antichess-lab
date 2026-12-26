#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '94p;437p' "$d/ep6.tsv" |"$d/expand" >"$d/ep7.tsv"
export COMPACT=$d/four-wide
BLACK_DEPTH=110 TARGET_COLOR=white bash bench/frontier/deep.sh ep7 60000000 13 5 2 "$d/ep7.tsv"
