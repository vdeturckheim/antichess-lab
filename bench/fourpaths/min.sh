#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
r=bench/fourpaths/puzzle
c++ -O3 -std=c++23 bench/minimum/check.cpp -o "$d/min-check"
c++ -O3 -std=c++23 bench/minimum/tree.cpp -o "$d/min-tree"
fen=$(sed -n '8p' "$d/ep5.tsv" |cut -f2)
"$d/min-check" 23 <<<"$fen" >"$r/min.json" 2>"$r/min.txt"
build/replay "$fen" "$r/min.json"
"$d/min-tree" 23 <<<"$fen" >"$r/root.csv"
