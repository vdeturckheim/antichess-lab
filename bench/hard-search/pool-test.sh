#!/usr/bin/env bash
set -euo pipefail
# Rebuild exactly the snapshot of independently replayed branches.
study=bench/hard-search
"$study/pool.sh" 5 build/pool5 23 "$study/pool5.rows"
fen=$(sed -n 5p tests/harder.fen)
for mode in graft cold;do
  name=build/$mode-b4
  unset POOL
  if [[ $mode == graft ]]; then export POOL=build/pool5.bin; fi
  BLACK_DEPTH=110 REPACK=6 taskset -c 4 build/graft 440000000 22 6 0 "$name.json" <<<"$fen" >"$name.csv" 2>"$name.edges"
  if grep -q '^win,' "$name.csv";then build/replay "$fen" "$name.json" >"$name.replay";fi
  cat "$name.csv"
  grep '^#' "$name.edges"
done
