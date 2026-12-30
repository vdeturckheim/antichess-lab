#!/usr/bin/env bash
# Repeat the successful transition from a five-piece to a four-piece pilot.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: regenerate.sh PILOT_BIN NEW_DIR' >&2; exit 2; }
export LC_ALL=C PILOT_SIDE=black PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_MERGE=first PILOT_DEFER_MISSING=1
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_RESET_DEPTH
: "${WDL:?absolute local table paths required}"
here=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$here/proposals.sh" final new
k=$(cat new/key)
if [[ ${FRESH:-0} == 1 ]];then
    n=0
    while read -r tag suffix cut cap profile scale;do
        sign=-1
        if [[ $suffix == c3d3 || $suffix == c3d4 || $suffix == h5h6g5e6h6h7 ]];then sign=1;fi
        n=$((n+1))
        PILOT_SIGN=$sign "$bin/pilot" "$k$suffix" "$cut" "$cap" "$profile" "$scale" \
            >>fresh 2>"$n.log"
    done < <(awk 'NR>1{print $1,$2,$3,$4,$18,$19}' "$here/final.tsv")
    cmp fresh new/plan
fi
export PILOT_SIGN=-1
if [[ -n ${EXTRA_TABLES:-} ]];then export WDL="$EXTRA_TABLES:$WDL";fi
if [[ ${RESUME:-1} == 1 ]];then
    bash "$here/proposals.sh" mixed old
    rc=0
    PILOT_RESET_DEPTH=14 "$bin/finish-small" "$k" old/plan 80000000 mixed >mixed.tsv 2>mixed.log ||rc=$?
    case "$rc" in
        0) from=mixed/1.dag ;;
        2) from=mixed/prefix ;;
        3) from=mixed/unfinished ;;
        *) echo 'Unrecognized outcome in the initial search.' >&2;exit 1;;
    esac
    # Stop exactly after 33.Kd4. A different table set may change this boundary.
    head -1955068 "$from" >checkpoint
    [[ $(wc -l <checkpoint) == 1955068 ]]
    if grep -Fq '?' checkpoint;then echo 'Checkpoint contains holes.' >&2;exit 1;fi
    export PILOT_RESUME_PREFIX="$PWD/checkpoint"
fi
if [[ -n ${QUEEN_TABLES:-} ]];then export WDL="$QUEEN_TABLES:$WDL";fi
PILOT_RESET_DEPTH=14 \
    "$bin/finish-small" "$k" new/plan 90000000 result >result.tsv 2>result.log
printf '%s\t1\n' "$k" >manifest
for c in verify verifybits;do
    "$bin/black/$c" result <manifest >"$c.sign"
    cmp "$c.sign" "$here/sign"
done
zstd -dc "$here/strategy.zst" |cmp - result/1.dag
