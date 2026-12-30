#!/usr/bin/env bash
# Match the TT experiment on exactly one Kb7 branch. Neither seed is a proof.
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: compare.sh GUARDED_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?set WDL to local table paths}"
here=$(cd "$(dirname "$0")"&&pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../../../../.."&&pwd)}
repo=$(cd "$week/../../.."&&pwd)
tools=$(realpath "$1")
mkdir "$2";cd "$2"
export WDL_PIECES=6 PILOT_PRUNE=6 PILOT_SIDE=white PILOT_SIGN=1
key=$(head -1 "$here/../scout/roots")h4h5b7a7g1g5h6g5
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search" "$here/holes.cpp" -o holes
for mode in baseline/recurrent guarded;do
    dest=${mode##*/}
    "$tools/$mode" "$key" 4 12500000 14 4 >"$dest.plan" 2>"$dest.log"
    printf '%s\t' "$dest"
    ./holes "$key" <"$dest.plan"
done
