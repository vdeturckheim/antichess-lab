#!/usr/bin/env bash
set -euo pipefail
s=bench/hard-search
d=build/bridge-root
mkdir -p "$d"
c++ -std=c++23 -O3 -DHARD_BRIDGE_DAG "$s/bridge.cpp" -o "$d/bridge"
c++ -std=c++23 -O3 "$s/check-dag.cpp" -o "$d/check"
fen=$(sed -n 5p tests/harder.fen)
gzip -dc "$s/proofs/b4-whole.dag.gz" >"$d/start"
for depth in 1 2 3;do
  base=$d/$depth
  (
    /usr/bin/time -f '%e,%M' -o "$base.time" "$d/bridge" "$depth" 1 2500000 "$fen" "$d/start" >"$base.dag" 2>"$base.log"
    "$d/check" "$fen" "$base.dag" >"$base.replay"
  ) &
  ids[$depth]=$!
done
{
  echo 'depth,tested,accepted,added,seconds,rss_kib,result,expanded,states,choices,height,max_quiet'
  for depth in 1 2 3;do
    wait "${ids[$depth]}"
    base=$d/$depth
    echo "$depth,$(head -1 "$base.log"|cut -d, -f3-5),$(cat "$base.time"),$(cat "$base.replay")"
  done
} >build/bridge-root.csv
cat build/bridge-root.csv
