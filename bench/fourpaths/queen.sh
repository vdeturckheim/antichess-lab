#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '388p' "$d/force4.tsv" |"$d/expand" >"$d/queen5.tsv"
"$d/expand" <"$d/queen5.tsv" >"$d/queen6.tsv"
export COMPACT=$d/four-wide
TARGET_COLOR=black bash bench/frontier/deep.sh queen6 26000000 3 8 2 "$d/queen6.tsv"
TARGET_COLOR=white bash bench/frontier/deep.sh queen5 40000000 3 8 2 "$d/queen5.tsv"
