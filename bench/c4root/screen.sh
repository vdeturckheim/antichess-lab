#!/usr/bin/env bash
set -euo pipefail
d=build/c4root
mkdir -p "$d"
for tool in expand dag propagate;do
 c++ -O3 -std=c++23 bench/frontier/$tool.cpp -o "$d/$tool"
done
c++ -O3 -std=c++23 bench/c4root/distinct.cpp -o "$d/distinct"
c++ -O3 -std=c++23 tests/replay.cpp -o "$d/check"
cp "$d/check" "$d/replay.new"
mv "$d/replay.new" build/replay
printf '\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1\n'|$d/expand|grep ^c2c4 >$d/root
$d/expand <$d/root >$d/two
$d/expand <$d/two >$d/three
export COMPACT=$d/dag RESET_LAYER=1 BLACK_DEPTH=22
TARGET_COLOR=black bash bench/frontier/deep.sh c4tri 18000000 16 7 1 $d/three
awk -F'\t' '{f="build/frontier/c4tri/"NR".csv";if((getline line < f)!=1)exit 1;close(f);if(line!~/^win,/)print}' "$d/three" >"$d/plans"
$d/expand <"$d/plans"|$d/distinct >"$d/four" 2>"$d/map"
wc -l "$d"/{plans,map,four}
TARGET_COLOR=white bash bench/frontier/deep.sh c4quad 5500000 16 7 1 $d/four
