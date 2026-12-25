#!/usr/bin/env bash
# Start from independently replayed 4.g4 and 4.Nh3 strategies.
set -euo pipefail
s=bench/hard-search
fen=$(sed -n 5p tests/harder.fen)
prefix=(c7c5 b4c5 a7a5 c5c6 b8c6)
c++ -std=c++20 -O3 bench/frontier/merge.cpp -o build/hard-merge
g4=$(build/paths fen "$fen" "${prefix[@]}" g2g4)
nh3=$(build/paths fen "$fen" "${prefix[@]}" g1h3)
"$s/assemble-g4.sh"
sed 's@contest/reset-b4-nc3@contest/dag-b4-nc3@' build/b4-g4.plan >build/b4-g4-dag.plan
build/paths join "$g4" <build/b4-g4-dag.plan >build/b4-g4-dag.json
build/replay "$g4" build/b4-g4-dag.json
build/hard-merge "$g4" build/b4-g4{,-dag}.json >build/b4-g4-min.json
build/replay "$g4" build/b4-g4-min.json
build/hard-merge "$nh3" build/repair-g1h3.json build/compare9-{g8h6,h7h3}-tree.json >build/b4-nh3-min.json
build/replay "$nh3" build/b4-nh3-min.json
