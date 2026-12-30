#!/usr/bin/env bash
# Reproduce the guided search. Only the final two verification passes prove a win.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: guide.sh PILOT_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C PILOT_SIDE=black PILOT_SIGN=-1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_MERGE=first PILOT_DEFER_MISSING=1
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_RESET_DEPTH
: "${WDL:?absolute local antichess table paths required}"
here=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
key=$(sed -n '2p' "$here/../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1a4h4
zstd -dc "$here/plan.zst" >plan
if [[ ${FRESH:-0} == 1 ]];then
    "$bin/pilot" "$key" 6 14500000 14 0 >fresh 2>pilot.log
    cmp plan fresh
fi
for depth in 6 28 99;do
    rc=0
    PILOT_RESET_DEPTH=$depth "$bin/finish-small" "$key" plan 135000000 "d$depth" >"$depth.tsv" 2>"$depth.log" || rc=$?
    if [[ $rc == 0 ]];then
        printf '%s\t1\n' "$key" >manifest
        for c in verify verifybits;do
            "$bin/black/$c" "d$depth" <manifest >"$c.sign"
        done
        cmp verify.sign verifybits.sign
        awk -v k="$key" '$1!=k||$2!=-1||NF!=6{exit 1}END{if(NR!=1)exit 1}' verify.sign
        cat verify.sign
        exit 0
    fi
    if [[ $rc == 3 && -s d$depth/unfinished ]];then
        export PILOT_RESUME_MOVES="$PWD/d$depth/unfinished"
        unset PILOT_RESUME_PREFIX
    elif [[ $rc == 2 && -s d$depth/prefix ]];then
        export PILOT_RESUME_PREFIX="$PWD/d$depth/prefix"
        unset PILOT_RESUME_MOVES
    else
        break
    fi
done
echo 'No verified strategy. See the logs in the supplied directory.' >&2
exit 1
