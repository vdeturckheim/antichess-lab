#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
p=$(cd "$d/../.." && pwd)
repo=$(cd "$p/../../.." && pwd)
shared=$(realpath "$1")
out=$(realpath -m "$2")
lib=$(realpath "$3")
mkdir "$out"
cd "$out"
awk '/^  const Board \*path/ {print "  std::vector<Board> prefix;"; found++}
     /^  bool repeats\(/ {
        print
        print "    for (const auto& q:prefix) if(q.turn==b.turn && q.side[0]==b.side[0] && q.side[1]==b.side[1] && !std::memcmp(q.pieces,b.pieces,sizeof b.pieces))return true;"
        found++; next
     } {print}
     END{if(found!=2)exit 1}' "$shared/profile.inc" >profile.inc
g++ -std=c++23 -march=native -O3 -DNDEBUG -DDFPN_WDL -I"$out" -I"$repo" \
   -I"$repo/bench/hard-search" -I"$p/bridge" "$d/emit.cpp" "$lib" -ldl -pthread -o emit
