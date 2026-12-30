#!/usr/bin/env bash
# Rebuild a Black strategy. Tables support discovery only.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: regenerate.sh PILOT_BIN NAME NEW_DIR' >&2;exit 2; }
export LC_ALL=C PILOT_SIDE=black PILOT_SIGN=-1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_MERGE=first PILOT_DEFER_MISSING=1
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_RESET_DEPTH
: "${WDL:?absolute local table paths required}"
here=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
name=$2
case "$name" in
    g1) suffix=h1g1f3g1 ;;
    h4) suffix=h1h4f3h4 ;;
    e1) suffix=h1e1f3e1 ;;
    h2) suffix=h1h2f3h2 ;;
    *) exit 2 ;;
esac
mkdir "$3";cd "$3"
key=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1a4h4h1h4h7g5h4h1g5f3$suffix
zstd -dc "$here/$name.plan.zst" >plan
if [[ ${FRESH:-0} == 1 ]];then
    "$bin/pilot" "$key" 4 103000000 14 0 >fresh 2>pilot.log
    cmp plan fresh
fi
for depth in 6 28 99;do
    cap=78500000
    if [[ "$depth" == 6 ]];then cap=24700000;fi
    rc=0
    PILOT_RESET_DEPTH=$depth "$bin/finish-small" "$key" plan "$cap" "d$depth" >"$depth.tsv" 2>"$depth.log" || rc=$?
    if [[ $rc == 0 ]];then
        printf '%s\t1\n' "$key" >manifest
        for c in verify verifybits;do
            "$bin/black/$c" "d$depth" <manifest >"$c.sign"
            cmp "$c.sign" "$here/$name.sign"
        done
        cp manifest "d$depth/manifest"
        ln -s "d$depth" verified
        exit 0
    fi
    unset PILOT_RESUME_MOVES PILOT_RESUME_PREFIX
    if [[ $rc == 3 && -s d$depth/unfinished ]];then
        export PILOT_RESUME_MOVES="$PWD/d$depth/unfinished"
    elif [[ $rc == 2 && -s d$depth/prefix ]];then
        export PILOT_RESUME_PREFIX="$PWD/d$depth/prefix"
    else
        break
    fi
done
echo 'No verified solution on this table set.' >&2
exit 1
