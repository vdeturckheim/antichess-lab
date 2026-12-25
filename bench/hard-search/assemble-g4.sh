#!/usr/bin/env bash
# Preserve solved siblings. Replace earlier incomplete continuations by
# independently replayed proof fragments and require fresh root replay.
set -euo pipefail
study=bench/hard-search
base=build/b4-g4
pos=$(build/paths fen "$(sed -n 5p tests/harder.fen)" c7c5 b4c5 a7a5 c5c6 b8c6 g2g4)
{
  awk '$7=="g2g4" && $1!="?"' build/runs/combined-5.plan
  awk 'NR==1{$1="build/contest/reset-b4-nc3.json";print}' "$study/g4.lines"
  read -r index line < <(sed -n 2p "$study/g4.lines")
  echo "build/direct-${line// /-}.json $line"
  cat build/split-king*/*.row
} |awk '{printf "%s",$1;for(j=8;j<=NF;++j)printf " %s",$j;print ""}' |build/paths select "$pos" >"$base.plan"
if grep -q '^?' "$base.plan"; then
  grep '^?' "$base.plan"
  exit 1
fi
build/paths join "$pos" <"$base.plan" >"$base.json"
build/replay "$pos" "$base.json" |tee "$base.replay"
