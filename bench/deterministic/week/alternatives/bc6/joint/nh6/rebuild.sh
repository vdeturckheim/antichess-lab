#!/usr/bin/env bash
# Rediscover the ten supplemental CPU cuts. No WDL is consulted on replay.
set -euo pipefail
export LC_ALL=C RAYON_NUM_THREADS=1 WDL_PIECES=6
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=14
unset PILOT_RESUME_MOVES PILOT_RESUME_PREFIX PILOT_MERGE
: "${WDL:?set WDL to one directory containing the files from tables.sha256}"
[[ $# == 2 ]] || { echo 'usage: rebuild.sh PILOT_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$1")
all=$(realpath "$WDL")
(cd "$all" && sha256sum --quiet -c "$d/tables.sha256")
mkdir "$2";cd "$2"
mkdir early late
while read -r hash name;do
    case "$name" in
        KBNPvB.gtbw|KBNPvN.gtbw) ln -s "$all/$name" "late/$name" ;;
        *) ln -s "$all/$name" "early/$name" ;;
    esac
done <"$d/tables.sha256"
export WDL=$PWD/early
cut -f2 "$d/pilots.tsv" |cmp - <(cut -f1 "$d/cuts.tsv")
count=0
while read -r id key slots stats;do
    ((++count))
    [[ $id == "$count" ]]
    if [[ $id == 10 ]];then export WDL=$PWD/early:$PWD/late;fi
    "$p/pilot" "$key" 4 "$slots" 14 6 >"$id.plan" 2>"$id.search"
    budget=5200000
    case "$id" in
        5)
            code=0
            "$p/finish" "$key" "$id.plan" "$budget" initial >initial.log 2>&1 || code=$?
            [[ $code == 2 && -s initial/prefix ]]
            export PILOT_RESUME_PREFIX=initial/prefix
            budget=21400000 ;;
        9) budget=13000000 ;;
        10) budget=18700000 ;;
    esac
    "$p/finish" "$key" "$id.plan" "$budget" "$id" >"$id.finish" 2>"$id.log"
    unset PILOT_RESUME_PREFIX
    zstd -qdc "$d/$id.dag.zst" |cmp - "$id/1.dag"
done <"$d/pilots.tsv"
test "$count" = 10
