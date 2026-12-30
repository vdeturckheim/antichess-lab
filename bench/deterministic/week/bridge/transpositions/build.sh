#!/usr/bin/env bash
set -euo pipefail
[[ $# == 1 ]] || { echo "usage: bash build.sh NEW_DIRECTORY" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../..")
mkdir -- "$1";cd "$1"
cc=("${CXX:-g++}" -O3 -march=native -std=c++23 -I"$repo" -I"$PWD")
# Keep the same White specialization as the standalone array checker.
sed -e 's/if (p.side) {/if (!p.side) {/g' \
    -e 's/enemy == bool(p.side)/enemy != bool(p.side)/g' \
    -e 's/White terminal win/Black terminal win/g' \
    -e 's/Black move/White move/g' \
    "$repo/bench/hard-search/check-dag.cpp" >white.inc
[[ $(grep -c 'if (!p.side) {' white.inc) == 2 ]]
grep -Fq 'enemy != bool(p.side)' white.inc
"${cc[@]}" "$d/array.cpp" -o black-array
"${cc[@]}" "$d/bits.cpp" -o black-bits
"${cc[@]}" -DTRANSPOSITION_WHITE "$d/array.cpp" -o white-array
"${cc[@]}" -DFORWARD_WHITE "$d/bits.cpp" -o white-bits
