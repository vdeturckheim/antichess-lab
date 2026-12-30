#!/usr/bin/env bash
# Every input to this experiment is White to play.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: regenerate.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(cd "$d/../../../../../../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
"${CXX:-g++}" -std=c++23 -O3 -DNDEBUG -DCERT_NODES=2000000 -I"$repo" -I"$w/jobs" -I"$repo/bench/hard-search" \
    "$week/calibration-comparison/trace.cpp" -o trace
zstd -qdc "$d/search.zst" >search
cut -d' ' -f1-5 search |./trace measured >trees
cut -d' ' -f1-15 search >without_time
cut -d' ' -f1-15 measured |cmp - without_time
zstd -qdc "$d/trees.zst" |cmp - trees
zstd -qdc "$d/signs.zst" >signs
"$w/check" <trees |cmp - signs
"$w/bits" <trees |cmp - signs
touch VERIFIED
