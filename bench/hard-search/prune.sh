#!/usr/bin/env bash
set -euo pipefail
s=bench/hard-search
mkdir -p build/prune
c++ -O3 -std=c++23 "$s/prune.cpp" -o build/prune/try
c++ -O3 -std=c++23 "$s/check-dag.cpp" -o build/prune/check
fen=$(sed -n 5p tests/harder.fen)
gzip -dc "$s/proofs/b4-whole.dag.gz" >build/prune/start
for batch in '0 1 2' '3 4 5';do
  for mode in $batch;do
    base=build/prune/$mode
    (
      /usr/bin/time -f '%e,%M' -o "$base.time" build/prune/try "$fen" build/prune/start "$mode" >"$base.dag" 2>"$base.log"
      build/prune/check "$fen" "$base.dag" >"$base.replay"
    ) &
    ids[$mode]=$!
  done
  for mode in $batch;do wait "${ids[$mode]}";done
done
{
  echo 'mode,swaps,seconds,rss_kib,result,expanded,states,choices,height,max_quiet'
  for mode in 0 1 2 3 4 5;do
    base=build/prune/$mode
    echo "$mode,$(cut -d, -f2 "$base.log"),$(cat "$base.time"),$(cat "$base.replay")"
  done
} >build/prune.csv
cat build/prune.csv
