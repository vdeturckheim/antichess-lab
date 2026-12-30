#!/usr/bin/env bash
# Build a private variant of an existing pilot. Leave the control intact.
set -euo pipefail
[[ $# == 2 ]] || { echo "usage: build.sh PILOT_BIN NEW_DIR" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$d/../../..")
repo=$(realpath "$w/../../..")
p=$w/recovery/strike/ten-g3/pilot
b=$(realpath "$1")
mkdir "$2"
cd "$2"
cp "$b/shared.cpp" .
awk '
    /^struct Compact \{/ {
        print "#include \"guide.hpp\""
        print
        print "  plan_hint::Guide guide;"
        ++field;next
    }
    {print}
    /expand\(b, tables, list\);/ {
        print "      guide.apply(b,list);"
        ++apply
    }
    END{if(field!=1 || apply!=2)exit 1}
' "$b/profile.inc" >profile.inc
awk '
    /^    search.visit\(1, root,/ {
        print "    search.guide.load(key,root,side);"
        n++
    }
    {print}
    /^    Extract out\{search\};/ {
        print "    std::cerr << \"guide\t\" << search.guide.choices.size() << char(9) << search.guide.matches << char(10);"
        m++
    }
    END{if(n!=1||m!=1)exit 1}
' "$p/pilot.cpp" >main.cpp
"${CXX:-g++}" -O3 -march=native -std=c++23 -DDFPN_WDL -I"$PWD" -I"$d" -I"$b" -I"$repo" \
   -I"$p" -I"$repo/bench/hard-search" -I"$w/bridge" -I"$w/recovery/forcing/guide" \
   main.cpp "$b/cargo/release/libleaf_guide.a" -ldl -pthread -o guided
