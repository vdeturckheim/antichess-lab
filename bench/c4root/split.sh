#!/usr/bin/env bash
set -euo pipefail
d=build/c4root
# Focus on the forced routes, and on 2.Qb3 against ...a6.
awk -F'\t' '$3=="-" && $1~/^c2c4(a7a6d1b3|d7d5c4d5|e7e6a2a3|c7c5b2b4|b8c6b2b4|b7b5c4b5(e7e6|d7d6|c8a6|b8a6))/ {print $1"\t"$2}' "$d/plus/rows" >"$d/split"
"$d/expand" <"$d/split" | "$d/expand" | "$d/distinct" >"$d/six" 2>"$d/sixmap"
wc -l "$d"/{split,six,sixmap}
COMPACT=$d/dag TARGET_COLOR=white RESET_LAYER=1 BLACK_DEPTH=24 \
  bash bench/frontier/deep.sh c4six 9500000 11 6 1 "$d/six"
