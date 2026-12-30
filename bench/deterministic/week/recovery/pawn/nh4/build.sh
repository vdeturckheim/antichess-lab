#!/usr/bin/env bash
# Generate a White-side specialization of the existing DAG tools.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$p/../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
w=$(realpath "$1")
out=$(realpath -m "$2")
mkdir "$out"
bash "$week/alternatives/d5/build.sh" "$w/jobs" "$out/shared"
cd "$out"
# Invert only the winner's color and the sign. In particular, do not
# invert the color comparison that tests whether an enemy piece exists.
sed -e 's/if (p.side) {/if (!p.side) {/g' \
    -e 's/enemy == bool(p.side)/enemy != bool(p.side)/g' \
    -e 's/White terminal win/Black terminal win/g' \
    -e 's/Black move/White move/g' \
    "$repo/bench/hard-search/check-dag.cpp" >white.inc
sed -e 's|../../../hard-search/check-dag.cpp|white.inc|' \
    -e 's/pos.board.side?1:-1/pos.board.side?-1:1/g' \
    "$week/bridge/verify.cpp" >verify.cpp
sed -e 's/other==bool(s.board.turn)/other!=bool(s.board.turn)/' \
    -e 's/else if(s.board.turn)/else if(!s.board.turn)/' \
    -e 's/s.board.turn?1:-1/s.board.turn?-1:1/' \
    "$week/bridge/verifybits.cpp" >verifybits.cpp
sed -e 's|../../../hard-search/check-dag.cpp|white.inc|' \
    -e 's/bool(b.side)/!bool(b.side)/g' \
    -e 's/ \&\& b.side)/ \&\& !b.side)/g' \
    -e 's/if(b.side/if(!b.side/g' \
    -e 's/if(boards\[j\].side)/if(!boards[j].side)/g' \
    -e 's/"white-win"/"black-win"/g' \
    -e 's/if(j.holes)filesystem::remove(dir\/"partial");/if(j.holes){filesystem::remove(dir\/"partial");return 2;}/' \
    "$week/bridge/join.cpp" >join.cpp
cc=("${CXX:-g++}" -std=c++23 -O3 -march=native -I"$out" -I"$repo" \
    -I"$repo/bench/hard-search" -I"$week/bridge" -I"$out/shared")
for t in verify verifybits join; do "${cc[@]}" "$t.cpp" -o "$t";done
"${cc[@]}" "$p/split.cpp" -o split
