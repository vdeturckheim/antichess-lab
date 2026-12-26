#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '2093p' "$d/full.tsv" |"$d/expand" >"$d/na.tsv"
"$d/expand" <"$d/na.tsv" >"$d/na2.tsv"
export COMPACT=$d/four-wide
TARGET_COLOR=white bash bench/frontier/deep.sh na 40000000 14 8 2 "$d/na.tsv"
TARGET_COLOR=black bash bench/frontier/deep.sh na2 6000000 14 8 2 "$d/na2.tsv"
