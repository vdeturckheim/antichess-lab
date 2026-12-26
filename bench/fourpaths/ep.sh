#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '447p' "$d/force4.tsv" |"$d/expand" >"$d/ep5.tsv"
"$d/expand" <"$d/ep5.tsv" >"$d/ep6.tsv"
export COMPACT=$d/four-wide
TARGET_COLOR=white bash bench/frontier/deep.sh ep5 30000000 6 8 2 "$d/ep5.tsv"
TARGET_COLOR=black bash bench/frontier/deep.sh ep6 10000000 10 8 2 "$d/ep6.tsv"
