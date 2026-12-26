#!/usr/bin/env bash
# Recompute the smaller-budget replication on one CPU thread.
set -euo pipefail
out=${1:?new output directory}
mkdir "$out"
out=$(realpath "$out")
mkdir "$out/log" "$out/wins"
c++ -O3 -std=c++23 -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE bench/hard-search/discount.cpp -o "$out/search"
c++ -O3 -std=c++23 bench/hard-search/check-dag.cpp -o "$out/check"
c++ -O3 -std=c++23 bench/learn-cost/collect.cpp -o "$out/collect"
awk -F'\t' '$1=="mustwin"&&!seen[$2]++{print ++n,$2}' proving-c4/rc1/{e5/ba4,h5/rc8,h4}/frontier.tsv >"$out/tasks"
export TARGET_COLOR=black RESET_LAYER=1 REPACK=1 DAG_ONLY=1 CLOSED_BITS=16
export BLACK_DEPTH=23 MOVE_ORDER=58 DISCOUNT=2
unset POOL
while read -r id fen;do
 [[ "$fen" == *' b '* ]] || continue
 f="$out/log/$id"
 export DAG_OUT="$out/wins/$id.dag"
 "$out/search" 100000 18 6 2 "$f.json" <<<"$fen" >"$f.csv" 2>"$f.log"
 if [[ -f "$DAG_OUT" ]];then
  if "$out/check" "$fen" "$DAG_OUT" >"$f.tmp" 2>"$f.err";then mv "$f.tmp" "$f.ok";fi
 fi
done <"$out/tasks"
"$out/collect" "$out/log" "$out/wins" <"$out/tasks" >"$out/small.csv"
