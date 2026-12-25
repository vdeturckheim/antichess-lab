#!/usr/bin/env bash
# Concentrate the completed b4 fragments around the five difficult moves.
set -euo pipefail
study=bench/hard-search
if [[ $# == 0 ]];then
  "$study/pool.sh" 5 build/train5 24 "$study/retry5.rows"
  for move in g1h3 c1a3 d2d3 g2g3 g2g4; do "$0" "$move" 4; done
  exit 0
fi
export BLACK_DEPTH=110 REPACK=6 POOL=build/train5.bin
fen=$(sed -n 5p tests/harder.fen)
prefix=(c7c5 b4c5 a7a5 c5c6 b8c6 "$1")
name=build/${PREFIX:-retry}-$1
taskset -c "$2" "${SOLVER:-build/graft}" 620000000 22 6 0 "$name.json" "${prefix[@]}" <<<"$fen" >"$name.tmp" 2>"$name.edges"
if grep -qE '^(win|loss),' "$name.tmp"; then
  leaf=$(build/paths fen "$fen" "${prefix[@]}")
  build/replay "$leaf" "$name.json" >"$name.replay"
  diff <(cut -d, -f1-2 "$name.tmp") "$name.replay"
fi
mv "$name.tmp" "$name.csv"
cat "$name.csv"
grep '^#' "$name.edges"
