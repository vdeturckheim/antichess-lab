#!/usr/bin/env bash
# Execute one full-root trial at a time and save the collection ledger.
set -euo pipefail
run(){
  local index=$1 name=build/runs/repack-$2 depth=$3 rounds=$4 core=$5 limit=$6 bits=$7 scale=$8
  local fen
  fen=$(sed -n "${index}p" tests/harder.fen)
  local args=("$limit" "$bits" "$scale" 0 "$name.json")
  BLACK_DEPTH="$depth" REPACK="$rounds" taskset -c "$core" build/compact "${args[@]}" <<<"$fen" >"$name.tmp" 2>"$name.edges"
  if grep -qE '^(win|loss),' "$name.tmp"; then
    build/replay "$fen" "$name.json" >"$name.replay"
    diff <(cut -d, -f1-2 "$name.tmp") "$name.replay"
  fi
  mv "$name.tmp" "$name.csv"
  cat "$name.csv"
}
run 2 nf3 96 8 8 150000000 22 6
run 5 b4 120 10 7 1600000000 24 6
run 6 h3 112 10 18 820000000 23 8
run 7 c3 112 10 18 1250000000 23 6
