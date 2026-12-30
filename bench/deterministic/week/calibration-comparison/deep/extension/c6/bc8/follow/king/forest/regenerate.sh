#!/usr/bin/env bash
# Use only a scratch directory. External WDL hints are never replay inputs.
set -euo pipefail
[[ $# == 4 ]]||{ echo 'usage: regenerate.sh WEEK_BIN PILOT_BIN POLICY_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?provide local antichess tables}"
here=$(cd "$(dirname "$0")"&&pwd)
week=$(realpath "$1")
pilot=$(realpath "$2")
policy=$(realpath "$3")
mkdir "$4";cd "$4"
bash "$here/build.sh" tools "$policy"
bash "$here/../cycles.sh" "$pilot" cycles
bash "$here/keys.sh" "$week" input
export WDL_PIECES=6 PILOT_PRUNE=6 PILOT_SIDE=white PILOT_SIGN=1
export PILOT_MERGE=first PILOT_DEFER_MISSING=1
args=();n=0
while read -r key;do
    n=$((n+1))
    cycles/recurrent "$key" 4 1680000 14 4 >"white.$n" 2>"white.$n.log"
    args+=("$key" "white.$n")
done <input/keys
tools/propose "${args[@]}" >white 2>white.log
zstd -dc "$here/white.zst"|cmp - white
export WDL_PIECES=5 PILOT_PRUNE=5 PILOT_SIDE=black
n=0
while read -r key;do
    n=$((n+1))
    child=${key}g6g5h4g5
    "$pilot/pilot" "$child" 3 2330000 14 4 >"$n.plan" 2>"$n.log"
    "$pilot/finish" "$child" "$n.plan" 1500000 "$n" >"$n.stats" 2>"$n.finish"
    printf '%s\t' "$key"
    { echo g6g5;cat "$n/1.dag"; }|paste -sd ' ' -
done <input/losses >wins
zstd -dc "$here/wins.zst"|cmp - wins
bash "$here/replay.sh" "$week" "$pilot/black" tools checked
