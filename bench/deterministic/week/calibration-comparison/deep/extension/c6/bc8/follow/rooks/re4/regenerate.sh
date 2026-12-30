#!/usr/bin/env bash
# Regenerate the pilot paths or complete their saved merge. No external downloads.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: regenerate.sh PILOT_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C PILOT_SIDE=black PILOT_SIGN=-1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_MERGE=first PILOT_DEFER_MISSING=1
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_RESET_DEPTH
: "${WDL:?absolute local antichess table paths required}"
here=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
key=$(sed -n '2p' "$here/../../rh4/rooks")h8g8h4g4g8g4c3c2h7g5c1a1g4e4
zstd -dc "$here/plan.zst" >plan
if [[ ${FRESH:-0} == 1 ]];then
    # Preserve all previously proposed paths except the three new replies.
    awk -v k="${key}a1e1e4e1" 'index($1,k)!=1 || substr($1,length(k)+1,4)!~/^(c2b2|c2b3|h5h6)$/' plan >new
    for moves in c2b2g5f3 c2b3g5e6 h5h6g5f3;do
        "$bin/pilot" "${key}a1e1e4e1$moves" 4 135000000 14 0 >>new 2>"$moves.log"
    done
    cmp plan new
fi
run(){
    local step=$1 depth=$2
    PILOT_RESET_DEPTH=$depth "$bin/finish-small" "$key" plan 135000000 "$step" >"$step.tsv" 2>"$step.log"
}
status=0
run first 6 || status=$?
if [[ $status == 3 && -s first/unfinished ]];then
    export PILOT_RESUME_MOVES="$PWD/first/unfinished"
    status=0
    run resumed 28 || status=$?
    if [[ $status == 3 && -s resumed/unfinished ]];then
        export PILOT_RESUME_MOVES="$PWD/resumed/unfinished"
        run full 99
        dir=full
    elif [[ $status == 0 ]];then
        dir=resumed
    else
        echo "Incomplete after a second pass." >&2
        exit 1
    fi
elif [[ $status == 0 ]];then
    dir=first
else
    echo 'No complete proposal on this table set.' >&2
    exit 1
fi
printf '%s\t1\n' "$key" >manifest
for check in verify verifybits;do
    "$bin/black/$check" "$dir" <manifest >"$check.sign"
    cmp "$check.sign" "$here/sign"
done
zstd -dc "$here/strategy.zst" |cmp - "$dir/1.dag"
