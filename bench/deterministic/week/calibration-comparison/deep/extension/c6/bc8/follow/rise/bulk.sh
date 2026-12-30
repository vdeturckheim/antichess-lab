#!/usr/bin/env bash
# Multi-root safety proposals with the exact indexed table for small
# boards. Large opening seeds need a literal-board queue and identity.
set -euo pipefail
[[ $# == 3 ]]||{ echo 'usage: bulk.sh POLICY_BIN SCOUT_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../../../.."&&pwd)}
repo=$(cd "$week/../../.."&&pwd)
nx=$week/recovery/strike/nxh3
queue=${QUEUE_DIR:-$week/alternatives/bc6/joint/safety/queue}
scout=$here/../pawns/scout
policy=$(realpath "$1")
src=$(realpath "$2")
mkdir "$3";cd "$3"
# Over eight pieces use the existing exact full-board dictionary. Its
# keys have >8 occupancy bits and cannot alias literal or orbit keys.
awk '
    {if(sub(/popcount\(x.occ\)>13/,"popcount(x.occ)>8"))++n;print}
    END{if(n!=1)exit 1}
' "$nx/kd8/orbit.inc" >id.inc
awk '
    /deque<Packed> oriented;/ {print "    deque<Board> large;";++n}
    /if \(n.occ\) \{/ {
        print "        if(popcount(n.occ)>8){"
        print "            index.push_back(UINT32_MAX-1); large.push_back(b);"
        print "        }else if(n.occ){"
        ++n;next
    }
    /if \(i != UINT32_MAX\)/ {
        print "        if(i==UINT32_MAX-1){"
        print "            require(!large.empty()); Board b=large.front(); large.pop_front(); return b;"
        print "        }"
        ++n
    }
    {print}
    END{if(n!=3)exit 1}
' "$queue/queue.inc" >queue.inc
awk '
    /^#include "kd8\/orbit.inc"/ {print "#include \"id.inc\"";++n;next}
    /^    void run\(Board p/ {print "    void run(const vector<Board>& roots){";++n;next}
    /^        add\(p\);/ {print "        for(const auto& b:roots)add(b);";++n;next}
    /^int main\(/ {exit}
    {print}
    END{if(n!=3)exit 1}
' "$src/propose.cpp" >bulk.cpp
cat "$here/main.inc" >>bulk.cpp
"${CXX:-g++}" -O3 -std=c++23 -DSMALL_ORBITS \
    -I"$scout" -I"$nx" -I"$repo" -I"$repo/bench/hard-search" -I"$src/base" bulk.cpp \
    "$policy/target/release/libleaf_guide.a" -ldl -pthread -o propose
