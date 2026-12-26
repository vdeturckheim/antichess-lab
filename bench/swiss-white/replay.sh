#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
s=bench/swiss-white
"$s/white-dag.sh" replay
# Keep the original UCI reconstruction and independent replay for each color.
sed -e 's@^      \[\[ \$target == black \]\]@      checker="$d/check";if [[ $target == white ]];then checker=build/hunt/check-white;fi@' \
    -e 's@result=\$("\$d/check"@result=$("$checker"@' bench/openhunt/replay.sh > "$d/swiss-replay"
bash "$d/swiss-replay" "$s"
p="$bishop d7d5 c3d5 d8d5 d1c2 d5g2 c2c7 g2f2"
c++ -std=c++23 -O3 bench/hard-search/paths.cpp -o "$d/swiss-paths"
fen=$("$d/swiss-paths" fen "$start" $p)
result=$("$d/check-white" "$fen" "$s/qf2.dag")
echo "$result"
[[ $result == win,1708941,19564,9575,78,43 ]]
