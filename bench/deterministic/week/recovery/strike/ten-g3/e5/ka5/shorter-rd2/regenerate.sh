#!/usr/bin/env bash
# Rebuild a proposal with the first White choice supplied at each
# position. Completion uses local table hints. Replay uses only moves.
set -euo pipefail
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1 WDL_PIECES=6
: "${WDL:?set WDL to your local antichess table directories}"
[[ $# == 1 ]] || { echo 'usage: regenerate.sh PILOT_BIN' >&2; exit 1; }
p=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../../../../../../.." && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
"${CXX:-g++}" -O2 -std=c++23 -I"$repo" "$d/reduce.cpp" -o "$t/reduce"
regen(){
    local name=$1 limit=$2
    local dir=$d/$name
    read -r key present <"$dir/manifest"
    [[ $present == 1 ]]
    zstd -qdc "$dir/inputs.zst" >"$t/inputs"
    "$t/reduce" "$key" "$t/large" <"$t/inputs" >"$t/plan" 2>"$t/count"
    cmp "$dir/count" "$t/count"
    "$p/finish" "$key" "$t/plan" "$limit" "$t/$name"
    zstd -qdc "$dir/stream.zst" |cmp - "$t/$name/1.dag"
}
regen nf4 60000000
regen rd2 48000000
bash "$d/replay.sh" "$p/white"
