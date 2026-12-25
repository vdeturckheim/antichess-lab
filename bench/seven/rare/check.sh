#!/usr/bin/env bash
set -euo pipefail
r=bench/seven/rare
d=build/rare
mkdir -p "$d"
c++ -O3 -std=c++20 "$r/replay.cpp" -o "$d/replay"
c++ -O3 -std=c++20 "$r/classify.cpp" -o "$d/classify"
gzip -dc "$r/exit.dag.gz" >"$d/exit.dag"
"$d/replay" "$r/draws.fen" "$d/exit.dag" >"$d/edges.csv"
cmp "$d/edges.csv" "$r/edges.csv"
cat "$r/draws.fen" "$d/edges.csv" |"$d/classify" >"$d/classes.csv"
cmp "$d/classes.csv" "$r/classes.csv"
