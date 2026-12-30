#!/usr/bin/env bash
# Build a separate safety seed planner. Nothing here modifies win search.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: cycles.sh PILOT_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
src=$week/recovery/strike/ten-g3/pilot
pilot=$(realpath "$1")
mkdir "$2";cd "$2"
cp "$pilot/shared.cpp" .
# A recurrent board may support an indefinite strategy, subject to every
# opponent response being covered. Skip EP cases at the back edge.
awk '
    /^      path\[depth\] = &b;/ {
        print
        print "      if (policySeed && !n.first && !n.pending && b.ep < 0) {"
        print "        for (int i=int(depth)-4; i>=0; i-=2) {"
        print "          auto &a=*path[i];"
        print "          if(a.ep!=b.ep || a.side[0]!=b.side[0] || a.side[1]!=b.side[1] ||"
        print "             std::memcmp(a.pieces,b.pieces,sizeof b.pieces)!=0) continue;"
        print "          n.pn = U(b.turn)==target ? 0 : infinity;"
        print "          n.dn = U(b.turn)==target ? infinity : 0;"
        print "          return;"
        print "        }"
        print "      }"
        ++n
        next
    }
    {print}
    END {if(n!=1)exit 1}
' "$pilot/profile.inc" >profile.inc
# Prefer a strategy leading to a finite exit. For the remaining component
# select one recurrent move per owner board. Both checkers regenerate all
# opponent moves, including transpositions and forced captures.
awk '
    /^    out.reduce\(\);/ {
        print
        print "    for(auto &v:out.nodes)if(!v.solved){"
        print "        if(v.choiceNode)v.choice=v.edges.at(0).move;"
        print "        v.solved=true;"
        print "    }"
        ++n
        next
    }
    {print}
    END {if(n!=1)exit 1}
' "$src/pilot.cpp" >policy.cpp
"${CXX:-g++}" -O3 -std=c++23 -march=native -DPILOT_POLICY -DDFPN_WDL \
    -I"$PWD" -I"$pilot" -I"$repo" -I"$src" -I"$repo/bench/hard-search" \
    -I"$week/bridge" -I"$week/recovery/forcing/guide" policy.cpp \
    "$pilot/cargo/release/libleaf_guide.a" -ldl -pthread -o recurrent
