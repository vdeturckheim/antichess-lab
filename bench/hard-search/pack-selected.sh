#!/usr/bin/env bash
# Join the precise fragment sets that were independently checked.
set -euo pipefail
s=bench/hard-search
if (($#==0));then set -- d2d3 ba3-d3 ba3-qd7 c1a3;fi
for key in "$@";do
  path=(c7c5 b4c5 a7a5 c5c6 b8c6)
  case $key in
    c1a3|d2d3) path+=("$key");;
    ba3-d3) path+=(c1a3 a5a4 a3e7 g8e7 d2d3);;
    ba3-qd7) path+=(c1a3 a5a4 a3e7 g8e7 d2d4 c6d4 d1d4 d8a5 d4d7);;
  esac
  fen=$(build/paths fen "$(sed -n 5p tests/harder.fen)" "${path[@]}")
  base=build/complete-$key
  gzip -dc "$s/joins/complete-$key.plan.gz" >"$base.plan"
  build/join-dag "$fen" <"$base.plan" >"$base.part"
  build/check-dag "$fen" "$base.part" >"$base.replay"
  diff <(awk -F, -v k="$key" '$1=="b4-"k".dag.gz" {sub(/^[^,]*,/,"");print}' "$s/strategy.csv") "$base.replay"
  mv "$base.part" "$base.dag"
  cat "$base.replay"
done
