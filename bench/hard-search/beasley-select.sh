#!/usr/bin/env bash
# Gather only independently verified fragments from this experiment.
set -euo pipefail
export LC_ALL=C
fen=$(sed -n 6p tests/harder.fen)
{
  for d in build/split-ash[0-9]*;do
    if compgen -G "$d/*.row" >/dev/null;then cat "$d"/*.row;fi
    awk '$2==6{$1="";$2="?";sub(/^ /,"");print}' "$d/inputs"
  done
} | build/paths transfer "$fen" >build/ash.candidates
build/paths select "$fen" <build/ash.candidates >build/ash.plan
awk '$1=="?"{$1=6;print}' build/ash.plan >build/ash.todo
wc -l build/ash.plan build/ash.todo
for key in c2c3 f2f3 g2g3 g2g4;do
  awk -v k="$key" '$3==k{n++}END{print k,n+0}' build/ash.todo
done
