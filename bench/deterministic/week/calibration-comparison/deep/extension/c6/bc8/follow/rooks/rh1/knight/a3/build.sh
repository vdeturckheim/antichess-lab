#!/usr/bin/env bash
# Keep the upstream pilot unchanged. The sole modification selects one
# descendant for graph extraction when the root's other moves remain open.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: build.sh WEEK_SOURCE PILOT_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
b=$(realpath "$2")
src=$week/recovery/strike/ten-g3/pilot
repo=$(cd "$week/../../.." && pwd)
mkdir "$3";cd "$3"
cp "$here/descend.inc" .
sed '/^    Extract out/i #include "descend.inc"
s/out.graph(1, b.board)/out.graph(chosen, board)/
s/out.write(0, b.board, key)/out.write(0, board, startKey)/' "$src/pilot.cpp" >descend.cpp
grep -Fq 'out.graph(chosen, board)' descend.cpp
grep -Fq 'out.write(0, board, startKey)' descend.cpp
"${CXX:-g++}" -O3 -march=native -std=c++23 -I"$b" -I"$repo" -I"$src" \
    -I"$repo/bench/hard-search" -I"$week/bridge" -I"$week/recovery/forcing/guide" \
    -DDFPN_WDL descend.cpp "$b/cargo/release/libleaf_guide.a" -ldl -pthread -o descend
