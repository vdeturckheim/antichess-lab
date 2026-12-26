#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
f=bench/frontier
c++ -O3 -std=c++23 "$f/expand.cpp" -o "$d/expand"
awk -F, 'NR==FNR{if($1~/^(a2a4|g2g3|b2b3|g2g4)/ && $2=="unknown") want[$1]=1;next}{split($0,t,"\t");if(t[1] in want)print}' "$f/results/third/results.csv" "$f/results/third/input.tsv" >"$d/back.tsv"
"$d/expand" <"$d/back.tsv" |awk -F'\t' '!seen[$2]++' >"$d/full.tsv"
wc -l "$d/back.tsv" "$d/full.tsv"
COMPACT="$d/four-wide" TARGET_COLOR=mover bash "$f/deep.sh" full 5000000 8 8 2 "$d/full.tsv"
