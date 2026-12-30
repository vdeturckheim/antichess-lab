#!/usr/bin/env bash
# Optional native search. WDL is an absolute colon-separated table path.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 ]] || { echo 'usage: generate.sh MOVE PILOT_DIR POLICY_BIN NEW_DIRECTORY' >&2; exit 2; }
: "${WDL:?set local WDL table directories}"
d=$(cd "$(dirname "$0")" && pwd)
m=$1
p=$(realpath "$2")
policy=$(realpath "$3")
mkdir -- "$4"
cd "$4"
unset PILOT_RESUME_MOVES PILOT_RESUME_PREFIX PILOT_REPLAN PILOT_GRAFT PILOT_MERGE
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6 PILOT_DEFER_MISSING=1
key=xc2c4b7b5c4b5d7d6d1a4c8h3g2h3b8c6b5c6g8h6a4a7a8a7a2a3a7a3b2a3h6g4h3g4f7f5g4f5e7e6f5e6e8f7e6f7d8d7c6d7h8g8f7g8b$m
task=pilot
case "$m" in
    c7c5) task=policy-seed;slots=105000000 ;;
    g7g6) task=policy-seed;slots=135000000 ;;
    d6d5|c7c6|g7g5|h7h6|h7h5) slots=76400000 ;;
    f8e7) slots=106400000;key+=g8h7;export PILOT_SIGN=-1 ;;
    *) echo 'unknown reply' >&2;exit 1 ;;
esac
case ${FROZEN:-0} in
    0) "$p/$task" "$key" 4 "$slots" 13 4 >seed 2>seed.log ;;
    1) zstd -qdc "$d/seeds/$m.zst" >seed ;;
    *) exit 2 ;;
esac
if [[ $task == policy-seed ]];then
    "$policy/propose" "$key" seed 27000000 8 /dev/null >candidate 2>finish.log
    for v in mail bits;do "$policy/$v" "$key" <candidate >"$v.stats";done
    cmp mail.stats bits.stats
    test -s mail.stats
    cat mail.stats
    echo 'White non-loss policy accepted.'
else
    export PILOT_RESET_DEPTH=14 PILOT_PATH_LIMIT=511
    if "$p/finish-small" "$key" seed 135000000 step >stats 2>finish.log;then
        built=step
    else
        test -s step/unfinished
        export PILOT_RESET_DEPTH=28 PILOT_RESUME_MOVES="$PWD/step/unfinished"
        "$p/finish-small" "$key" seed 130000000 retry >retry.stats 2>retry.log
        built=retry
    fi
    printf '%s\t1\n' "$key" >manifest
    for v in verify verifybits;do "$p/white/$v" "$built" <manifest >"$v.tsv";done
    cmp verify.tsv verifybits.tsv
    awk -v k="$key" -v s="$PILOT_SIGN" '$1!=k || $2!=s || NF!=6{exit 1}END{if(NR!=1)exit 1}' verify.tsv
    cat verify.tsv
    echo 'White winning strategy accepted.'
    mv "$built/1.dag" candidate
fi
if zstd -qdc "$d/data/$m.zst" | cmp -s - candidate;then
    echo 'The stream matches the archived proof.'
else
    echo 'The stream differs from the archived proof. Local tables can change search choices.'
fi
