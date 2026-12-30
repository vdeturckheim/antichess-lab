#!/usr/bin/env bash
# Verify both subtrees from the original archives, then audit all
# Black replies to the fixed White strategy under 1.c4 Nc6.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
w=$(realpath "$1")
mkdir "$2"
t=$(realpath "$2")
white=${WHITE_DAG_BIN:-$w/white}
if [[ ! -x $white/verifybits ]]; then
    white=$t/white
    bash "$week/recovery/pawn/nh4/build.sh" "$w" "$white"
fi
WHITE_DAG_BIN=$(realpath "$white")
export WHITE_DAG_BIN
"${CXX:-g++}" -std=c++23 -O2 -I"$repo" "$d/edges.cpp" -o "$t/edges"
bash "$d/../joint/replay.sh" "$w" "$t/c6"
bash "$d/../joint/nh6/replay.sh" "$w" "$t/nh6"
bash "$d/assemble.sh" "$w" "$WHITE_DAG_BIN" "$t"
cmp "$t/route.tsv" "$d/route.tsv"
cmp "$t/pending.tsv" "$d/pending.tsv"
