#!/usr/bin/env bash
# Extend three independently replayed pools with nearby legal positions.
set -euo pipefail
base=build/bridge
mkdir -p "$base"
c++ -O3 -std=c++23 -mcpu=native bench/hard-search/bridge.cpp -o build/contest/bridge
echo 'move,depth,rounds,initial_states,extended_states,cost,peak_rss_kib,search_s,elapsed_ns' >"$base/results.csv"
for move in g1h3 g2g4 g2g3;do
  case $move in
    g1h3) file=build/b4-nh3-min.json;;
    g2g4) file=build/b4-g4-min.json;;
    g2g3) file=build/focus-g2g3-min.json;;
  esac
  fen=$(build/paths fen "$(sed -n 5p tests/harder.fen)" c7c5 b4c5 a7a5 c5c6 b8c6 "$move")
  build/replay "$fen" "$file"
  for depth in 1 2 3;do
    out=$base/$move-$depth
    start=$(date +%s%N)
    /usr/bin/time -o "$out.time" -f '%M,%e' build/contest/bridge "$depth" 1 2000000 "$fen" "$file" >"$out.json" 2>"$out.steps"
    build/replay "$fen" "$out.json" >"$out.replay"
    elapsed=$(($(date +%s%N)-start))
    info=$(grep '^result,' "$out.steps"|cut -d, -f2-)
    test "$(cat "$out.replay")" = "win,${info##*,}"
    echo "$move,$depth,1,$info,$(cat "$out.time"),$elapsed"|tee -a "$base/results.csv"
  done
done
