#!/usr/bin/env bash
# Two deeper closure searches on the original state set.
set -euo pipefail
fen=$(sed -n 5p tests/harder.fen)
d=build/bridge-root
for depth in 1 2;do
  base=$d/repeat-$depth
  (
    /usr/bin/time -f '%e,%M' -o "$base.time" "$d/bridge" "$depth" "$((4-depth))" 3500000 "$fen" "$d/start" >"$base.dag" 2>"$base.log"
    "$d/check" "$fen" "$base.dag" >"$base.replay"
  ) &
  ids[$depth]=$!
done
{
  echo 'depth,passes,tested,accepted,added,seconds,rss_kib,result,expanded,states,choices,height,max_quiet'
  for depth in 1 2;do
    wait "${ids[$depth]}"
    base=$d/repeat-$depth
    stats=$(awk -F, '$1=="round"{n++;t+=$3;a+=$4;h+=$5}END{print n","t","a","h}' "$base.log")
    echo "$depth,$stats,$(cat "$base.time"),$(cat "$base.replay")"
  done
} >build/bridge-repeat.csv
cat build/bridge-repeat.csv
