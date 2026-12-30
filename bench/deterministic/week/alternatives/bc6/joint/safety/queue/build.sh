#!/usr/bin/env bash
# Generate a proposal binary only. Reuse the public flat representation,
# including its exact-key comparison and literal unpacking.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: build.sh POLICY_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../../../..")}
nx=$week/recovery/strike/nxh3
repo=$(realpath "$week/../../..")
p=$(realpath "$1")
mkdir "$2"
cd "$2"
awk '
    /auto slots=bit_ceil/ {
        print "        require(cap>=16 && cap<=600000000);"
        print "        auto slots=cap+cap/5;"
        print "        require(slots<UINT32_MAX);"
        ++reserve; next
    }
    /for\(auto j=h&mask;/ {
        print "        auto j=static_cast<size_t>((static_cast<unsigned __int128>(h)*(mask+1))>>64);"
        print "        for(;;j=(j==mask ? 0 : j+1)){"
        ++probe; next
    }
    /^struct Packed / {
        print
        print "    explicit Packed(const Node& n):occ(n.occ),men(n.men){require(occ);}"
        ++packed; next
    }
    {print}
    END {if(reserve!=1||probe!=1||packed!=1)exit 1}
' "$d/../flat.inc" >dense.inc
awk '
    /^struct Node / {
        print "#include \"dense.inc\""
        print "#include \"queue.inc\""
        ++node; next
    }
    /^    unordered_map<Id,Node,Hash> graph;/ {print "    Flat graph;"; ++graph; next}
    /^        deque<Board> q;/ {print "        IndexedQueue q(graph);"; ++queue; next}
    /q.push_back\(b\);/ {sub(/q.push_back\(b\);/,"q.push(h,b);"); ++push}
    /Board b=q.front\(\);q.pop_front\(\);/ {print "            Board b=q.take();"; ++pop; next}
    /^    s.graph.reserve/ {
        print "    require(popcount(p.board.side[0]|p.board.side[1])<=8);"
        sub(/min<uint64_t>\(23000000,s.cap\)/,"s.cap")
        ++reserve
    }
    {print}
    END {if(node!=1||graph!=1||queue!=1||push!=1||pop!=1||reserve!=1)exit 1}
' "$nx/propose.cpp" >indexed.cpp
"${CXX:-g++}" -std=c++23 -O3 -DSMALL_ORBITS -I"$repo" -I"$repo/bench/hard-search" \
    -I"$nx" -I"$d" indexed.cpp "$p/target/release/libleaf_guide.a" -ldl -pthread -o propose
