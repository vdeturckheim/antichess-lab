#!/usr/bin/env bash
# Apply distinct-choice heuristics after one complete graph extension.
set -euo pipefail
fen=$(sed -n 5p tests/harder.fen)
input=build/bridge-root/3.dag
build/prune/check "$fen" "$input" >build/prune/input.replay
diff build/bridge-root/3.replay build/prune/input.replay
for mode in 4 5;do
  base=build/prune/refine-$mode
  (
    /usr/bin/time -f '%e,%M' -o "$base.time" build/prune/try "$fen" "$input" "$mode" >"$base.dag" 2>"$base.log"
    build/prune/check "$fen" "$base.dag" >"$base.replay"
  ) &
  ids[$mode]=$!
done
{
  head -1 build/prune.csv
  for mode in 4 5; do
    wait "${ids[$mode]}"
    base=build/prune/refine-$mode
    echo "$mode,$(cut -d, -f2 "$base.log"),$(cat "$base.time"),$(cat "$base.replay")"
  done
} >build/refine.csv
cat build/refine.csv
