#!/usr/bin/env bash
# Generate the optional proposal engine against the same public source
# and guide used by build-policy.sh. Keep both independent replayers intact.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: build.sh POLICY_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../../..")}
nx=$week/recovery/strike/nxh3
repo=$(realpath "$week/../../..")
p=$(realpath "$1")
mkdir "$2"
cd "$2"
awk '
    /^struct Node / {print "#include \"flat.inc\"";++node;next}
    /^    unordered_map<Id,Node,Hash> graph;/ {print "    Flat graph;";++graph;next}
    /^        deque<Board> q;/ {print "        deque<Packed> q;";++queue;next}
    /^    s.graph.reserve/ {
        print "    require(popcount(p.board.side[0]|p.board.side[1])<=8);"
        sub(/min<uint64_t>\(23000000,s.cap\)/,"s.cap")
        ++reserve
    }
    {print}
    END {if(node!=1||graph!=1||queue!=1||reserve!=1)exit 1}
' "$nx/propose.cpp" >flat.cpp
"${CXX:-g++}" -std=c++23 -O3 -DSMALL_ORBITS -I"$repo" -I"$repo/bench/hard-search" \
    -I"$nx" -I"$d" flat.cpp "$p/target/release/libleaf_guide.a" -ldl -pthread -o propose
