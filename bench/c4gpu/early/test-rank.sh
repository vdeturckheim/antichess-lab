#!/usr/bin/env bash
# From the repository root. Pass a frozen worker snapshot for a full comparison.
set -euo pipefail
export LC_ALL=C
p=bench/c4gpu/early
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
g++ -std=c++20 -O3 -ffp-contract=off "$p/rank.cpp" -o "$tmp/rank.native"
sed -n '/^rank(){/,/^}/p' "$p/adaptive.sh" >"$tmp/function"
cp "$p/schedule.awk" "$tmp/"
if [[ $# == 1 ]];then
  cp "$1"/{estimates,children.tsv,todo.tsv} "$tmp/"
  WIDTH=17
  count=10000000
else
  WIDTH=5
  count=200
  # Synthetic paths exercise multiple stems, transpositions and clocks.
  for stem in xa2a3 xb2b3 xc2c3;do
    for i in {1..30};do
      printf '%s%03d\t8/7p/8/8/8/8/8/8 %s - - %d 1\n' "$stem" "$i" "$([[ $stem == xb* ]] && echo b || echo w)" "$((i))"
    done
  done >"$tmp/children.tsv"
  awk 'BEGIN{OFS="\t"}{print $1,"8/7p/8/8/8/8/8/8",$3,"-","-",NR,1}' "$tmp/children.tsv" | sed 's/\t/ /2g' >"$tmp/todo.tsv"
  awk '{print $1,NR+1,91-NR,12,0}' "$tmp/todo.tsv" >"$tmp/estimates"
fi
cd "$tmp"
source function
awk -v n="$count" 'BEGIN{for(i=0;i<n;i++)printf "%.17g\n",rand()}' >rank.jitter
for wave in 213 214 215;do
  for input in children.tsv todo.tsv;do
    limit=2400
    if [[ $input == todo.tsv ]];then limit=330;fi
    if (( count == 200 ));then limit=14;fi
    touch rank.stop
    start=$(date +%s%3N)
    rank "$input" "$limit" >expected
    mid=$(date +%s%3N)
    rm rank.stop
    ./rank.native "$WIDTH" "$wave" "$limit" estimates "$input" rank.jitter >actual
    echo "$wave $input $((mid-start)) $(($(date +%s%3N)-mid))"
    cmp expected actual
  done
done
head -n 1 rank.jitter >short
mv short rank.jitter
rank "$input" "$limit" >fallback
cmp expected fallback
