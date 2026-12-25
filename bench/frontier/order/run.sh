#!/usr/bin/env bash
set -euo pipefail
d=build/order
r=bench/frontier/order
mkdir -p "$d"
c++ -std=c++23 -O3 bench/hard-search/check-dag.cpp -o "$d/check"
if [[ $# -eq 0 ]];then
  while IFS=, read -r id cap discount order scale slack rest;do
    [[ $id == id ]] && continue
    out=$id-$discount-$order-$scale-$slack
    if [[ -f "$r/$out.dag.gz" ]];then
      fen=$(awk -F'\t' -v i="$id" '$1==i{print $3}' "$r/roots.tsv")
      gzip -dc "$r/$out.dag.gz" > "$d/$out.dag"
      "$d/check" "$fen" "$d/$out.dag" |cmp - "$r/$out.checked"
    fi
  done <"$r/results.csv"
  exit
fi
id=$1 cap=$2 discount=$3 order=$4 scale=$5 slack=$6
out=$id-$discount-$order-$scale-$slack
fen=$(awk -F'\t' -v i="$id" '$1==i{print $3}' "$r/roots.tsv")
test -n "$fen"
c++ -O3 -mcpu=native -std=c++23 -DHARD_CLOSED -DHARD_SEED -DHARD_FREEZE \
  bench/hard-search/discount.cpp -o "$d/frozen"
"$d/frozen" --test
tmp=$(mktemp -d "$d/attempt.XXXXXXXX")
DAG_OUT="$tmp/out.dag" REPACK=1 DAG_ONLY=1 CLOSED_BITS=21 \
  DISCOUNT="$discount" MOVE_ORDER="$order" TARGET_COLOR=black \
  "$d/frozen" "$cap" 23 "$scale" "$slack" "$tmp/out.json" <<<"$fen"
if [[ -s $tmp/out.dag ]];then
  "$d/check" "$fen" "$tmp/out.dag"
  if [[ -f "$r/$out.dag.gz" ]];then
    gzip -dc "$r/$out.dag.gz" |cmp - "$tmp/out.dag"
  fi
fi
