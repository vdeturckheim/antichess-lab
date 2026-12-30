#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: fast.sh POLICY_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../../../../.."&&pwd)}
repo=$(cd "$week/../../.."&&pwd)
nx=$week/recovery/strike/nxh3
queue=${QUEUE_DIR:-$week/alternatives/bc6/joint/safety/queue}
policy=$(realpath "$1")
mkdir "$2";cd "$2"
WEEK_DIR=$week bash "$queue/build.sh" "$policy" base
awk '
    /^struct Search\{/ {print "#include \"hint.inc\"";print;print "    Hints hints; size_t earlyHits=0;";++n;next}
    /^        add\(p\);/ {print "        hints.read(owner,cap);";++n}
    /^            if\(h.prior>=0\)/ {
        print "            if(h.prior<0)h.prior=hints.get(b);"
        print "            require(h.prior<int(opts.size()));"
        ++n
    }
    /^            vector<pair<int,int>> order/ { print "#include \"reached.inc\"";++n }
    /^                int score=\(graph.contains/ {
        print "                int score=(!early && graph.contains(id(t))?100000:0);";++n;next
    }
    /^                if\(graph.contains\(id\(t\)\)\|\|label/ {
        print "                if((!early && graph.contains(id(t)))||label(t)>0){";++n;next
    }
    /^        cerr<<"processed / {print "        cerr<<\"hint moves \"<<hints.used<<\" direct \"<<earlyHits<<char(10);";++n}
    {print}
    END {if(n!=7)exit 1}
' base/indexed.cpp >propose.cpp
"${CXX:-g++}" -O3 -std=c++23 -DSMALL_ORBITS \
    -I"$here" -I"$nx" -I"$repo" -I"$repo/bench/hard-search" -I"$queue" -Ibase propose.cpp \
    "$policy/target/release/libleaf_guide.a" -ldl -pthread -o propose
