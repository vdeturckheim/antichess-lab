#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$d/../..")
repo=$(realpath "$w/../../..")
mkdir "$1"
cc=("${CXX:-g++}" -std=c++23 -O3 -I"$repo")
if [[ -n ${SQLITE_INCLUDE:-} ]];then cc+=(-I"$SQLITE_INCLUDE");fi
"${cc[@]}" "$d/merge.cpp" -l:libsqlite3.so.0 -lzstd -o "$1/merge"
"${cc[@]}" "$w/armsprint/census/tree.cpp" -o "$1/trees"
"${cc[@]}" "$w/a4/siblings.cpp" -o "$1/siblings"
