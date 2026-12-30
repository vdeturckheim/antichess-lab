#!/usr/bin/env bash
# Optional search regeneration from the saved plan for all nine replies.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: regenerate.sh PILOT_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C PILOT_SIDE=black PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_MERGE=first PILOT_DEFER_MISSING=1
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_RESET_DEPTH
: "${WDL:?absolute local table paths required}"
here=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
ng=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1a4h4h1h4h7g5
k=${ng}h4h3g5h3
zstd -dc "$here/plan.zst" >plan
if [[ ${FRESH:-0} == 1 ]];then
    # The 33.Kd3 Kd7 proposal is a transfer from a previous search.
    # Reuse only that part of the archive, and rerun the other eight.
    awk -v h="${k}c3d3c8d7" 'index($1,h)==1' plan >fresh
    for m in c3b2 c3b3 c3b4 c3c2 c3c4 c3d2 c3d4 h5h6;do
        cap=22000000
        if [[ $m == c3d4 || $m == c3c2 ]];then cap=105000000;fi
        PILOT_SIGN=1 "$bin/pilot" "$k$m" 4 "$cap" 14 0 >>fresh 2>"$m.log"
    done
    cmp plan fresh
fi
export PILOT_SIGN=-1
for depth in 6 28 99;do
    rc=0
    PILOT_RESET_DEPTH=$depth "$bin/finish-small" "$k" plan 80000000 "d$depth" >"$depth.tsv" 2>"$depth.log" || rc=$?
    if [[ $rc == 0 ]];then
        printf '%s\t1\n' "$k" >manifest
        for c in verify verifybits;do
            "$bin/black/$c" "d$depth" <manifest >"$c.sign"
            cmp "$c.sign" "$here/sign"
        done
        zstd -dc "$here/strategy.zst" |cmp - "d$depth/1.dag"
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
echo 'No verified result on this table set.' >&2
exit 1
