#!/usr/bin/env bash
# Apply distinct-choice heuristics after one complete graph extension.
set -euo pipefail
fen=$(sed -n 5p tests/harder.fen)
case ${1:-3} in
  3) key=3;name=refine;report=build/refine.csv;;
  full) key=full;name=full-refine;report=build/refine-full.csv;;
  *) echo "Expected 3 or full" >&2;exit 1;;
esac
input=build/bridge-root/$key.dag
build/prune/check "$fen" "$input" >build/prune/input.replay
diff build/bridge-root/$key.replay build/prune/input.replay
for mode in 4 5;do
  base=build/prune/$name-$mode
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
    base=build/prune/$name-$mode
    echo "$mode,$(cut -d, -f2 "$base.log"),$(cat "$base.time"),$(cat "$base.replay")"
  done
} >"$report"
cat "$report"
