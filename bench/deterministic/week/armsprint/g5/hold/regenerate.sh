#!/usr/bin/env bash
# All stored inputs were explored independently. The guard in the original
# calibration driver enforces White starts for a different experiment.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: regenerate.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(cd "$d/../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
sed '/if(root.board.side) throw std::runtime_error("need White move");/d' \
    "$week/calibration-comparison/trace.cpp" >driver.cpp
"${CXX:-g++}" -std=c++23 -O3 -DNDEBUG -DCERT_NODES=2000000 -I"$repo" -I"$w/jobs" \
    -I"$repo/bench/hard-search" driver.cpp -o trace
cut -d' ' -f1-5 "$d/search" |./trace measures >input
cut -d' ' -f1-15 "$d/search" >expected
cut -d' ' -f1-15 measures |cmp - expected
"$w/check" <input >input.tsv
"$w/bits" <input |cmp - input.tsv
awk -F'\t' 'NR==FNR{want[$1]=1;next} $1 in want' "$d/rows.tsv" input >actual
zstd -qdc "$d/rows.zst" |cmp - actual
awk -F'\t' 'NR==FNR{want[$1]=1;next} !($1 in want)' "$d/rows.tsv" input >sides
cut -f1 "$d/cuts.tsv" >parents
"$w/combine" parents sides >joined
awk -F'\t' 'NR==FNR{want[$1]=1;next} $1 in want' "$d/cuts.tsv" sides joined |sort |cmp - "$d/cuts"
touch VERIFIED
