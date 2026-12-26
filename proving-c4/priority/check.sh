#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
c++ -std=c++23 -O3 rank.cpp -o "$d/rank"
"$d/rank" <train.csv >"$d/scores"
awk -f metrics.awk "$d/scores"
# Score fresh positions with labels masked. No row from the same third
# move can influence the model that scores it.
{ cat train.csv; tail -n +2 test.csv |awk -F, 'BEGIN{OFS=","}{$NF=-1;print}'; } |
  "$d/rank" >"$d/hidden"
awk -F, 'NR==FNR{label[$1"/"$2]=$NF;next}
  FNR==1{print;next}
  $4==-1{print $1,$2,$3,label[$1"/"$2],$5}' OFS=, test.csv "$d/hidden" |
  awk -f metrics.awk
