#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
f=bench/frontier
mkdir -p "$d"
awk -F, 'NR==FNR{if($1~/^(a2a4|g2g3|b2b3|g2g4)/ && $2=="unknown") want[$1]=1;next}{split($0,t,"\t");if(t[1] in want)print}' "$f/results/openings/results.csv" "$f/results/openings/input.tsv" >"$d/four.tsv"
wc -l "$d/four.tsv"
c++ -O3 -std=c++23 -DWIDE_DFPN "$f/dag.cpp" -o "$d/four-wide"
COMPACT="$d/four-wide" TARGET_COLOR=white bash "$f/deep.sh" four 100000000 8 8 2 "$d/four.tsv"
