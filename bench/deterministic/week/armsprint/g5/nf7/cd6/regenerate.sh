#!/usr/bin/env bash
# Optional independent rediscovery. Proof replay needs no table files.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 ]] || { echo "usage: regenerate.sh WEEK_BIN PILOT_BIN TABLE_DIRECTORY NEW_DIR" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(cd "$d/../../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
w=$(realpath "$1")
p=$(realpath "$2")
tables=$(realpath "$3")
mkdir "$4"; cd "$4"
mkdir input
while read -r sha name;do
    [[ "$name" =~ ^[A-Z]+v[A-Z]+\.[sg]tb[wz]$ ]]
    ln -s "$tables/$name" "input/$name"
done <"$d/tables.sha256"
(cd input && sha256sum --quiet -c "$d/tables.sha256")
export WDL="$PWD/input" WDL_PIECES=6 PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
sed '/if(root.board.side) throw std::runtime_error("need White move");/d' \
    "$week/calibration-comparison/trace.cpp" >driver.cpp
"${CXX:-g++}" -std=c++23 -O3 -DNDEBUG -DCERT_NODES=2000000 -I"$repo" -I"$w/jobs" \
    -I"$repo/bench/hard-search" driver.cpp -o trace
cut -d' ' -f1-5 "$d/search" |./trace measures >trees
cut -d' ' -f1-15 "$d/search" |cmp - <(cut -d' ' -f1-15 measures)
zstd -qdc "$d/trees.zst" |cmp - trees
k=xc2c4b7b5c4b5d7d6a2a4b8c6b5c6g8h6g2g4h6g4d1c2g4f2c2h7h8h7e1f2h7h2h1h2g7g5h2h4g5h4f1h3c8h3g1h3d8b8h3g5b8b2g5f7b2c1f7d6c7d6
while read -r tail sign slots profile scale rest;do
    [[ "$tail" =~ ^[a-h1-8nqrk]+$ ]]
    mkdir "$tail"
    export PILOT_SIGN="$sign"
    "$p/pilot" "$k$tail" 3 "$slots" "$profile" "$scale" \
        >"$tail/plan" 2>"$tail/log"
    "$p/finish-small" "$k$tail" "$tail/plan" 12500000 "$tail/out" >"$tail/finish"
    zstd -qdc "$d/$tail.zst" |cmp - "$tail/out/1.dag"
done <"$d/pilot.tsv"
bash "$d/replay.sh" "$w" "$p/white" audit
touch VERIFIED
