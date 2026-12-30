#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../.." && pwd)
mkdir -- "$1"
out=$(cd "$1" && pwd)
awk -v hdr="$d/../../experiments/cpu/relative.inc" '
    /^struct Compact [{]$/ {
        print; while ((getline row < hdr) > 0) print row
        close(hdr); seen++; next
    }
    /    U us = shedCost/ {
        print "    U us = prior(b,b.turn), them = prior(b,b.turn ^ 1);"
        getline; seen++; next
    }
    /      U next = smaller\(phi,/ {
        print "      U next = smaller(phi, second + 1 + allowance(second, best, U(b.turn) == target) + (slack ? second / slack : 0));"
        seen++; next
    }
    /proof.size\(\) > 32000000/ {sub(/32000000/, "130000")}
    /^int main\(/ {seen++; exit}
    {print}
    END {if (seen != 4) exit 1}
' "$repo/bench/hard-search/compact.cpp" > "$out/profile.inc"
flags=(-std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search" -I"$out")
c++ "${flags[@]}" "$d/split.cpp" -o "$out/split"
c++ "${flags[@]}" "$d/../../combine/combine.cpp" -o "$out/combine"
c++ "${flags[@]}" "$d/../../check.cpp" -o "$out/check"
c++ "${flags[@]}" "$d/bits.cpp" -o "$out/bits"
