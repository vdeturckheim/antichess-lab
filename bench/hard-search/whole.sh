#!/usr/bin/env bash
# Requires the layered search, final focus work and both leverage passes.
set -euo pipefail
s=bench/hard-search
fen=$(sed -n 5p tests/harder.fen)
{
  awk '!($5=="c5c6" && $7~/^(c1a3|g1h3|g2g3|g2g4|d2d3)$/){print}' build/runs/combined-5.plan
  for m in g1h3 g2g3 g2g4 d2d3 c1a3;do
    case $m in
      c1a3) file=build/complete-c1a3.dag;;
      d2d3) file=build/complete-d2d3.dag;;
      *) file=build/leverage2/$m.json;;
    esac
    echo "$file c7c5 b4c5 a7a5 c5c6 b8c6 $m"
  done
} >build/whole.plan
build/join-dag "$fen" <build/whole.plan >build/b4.part
build/check-dag "$fen" build/b4.part |tee build/b4.replay
mv build/b4.part build/b4.dag
