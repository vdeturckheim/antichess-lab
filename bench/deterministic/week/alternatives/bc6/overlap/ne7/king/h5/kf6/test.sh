#!/usr/bin/env bash
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: test.sh PILOT_BIN ADAPTER_BIN NEW_DIRECTORY' >&2; exit 2; }
: "${WDL:?Set WDL to local antichess table directories}"
d=$(cd "$(dirname "$0")" && pwd)
tools=$(realpath "$1")/white
finish=$(realpath "$2")/finish
mkdir "$3"
cd "$3"
export PILOT_SIDE=white
unset RESUME_DIR PILOT_MERGE
zstd -qdc "$d/demo.zst" >plan
k=$(cut -f1 "$d/demo.tsv")
printf '%s\t1\n' "$k" >manifest
verify() {
    local t=$1
    for v in verify verifybits; do
        "$tools/$v" "$t" <manifest >"$t/$v"
    done
    cmp "$t/verify" "$t/verifybits"
    awk '$2!=1{exit 1}' "$t/verify"
}
"$finish" "$k" plan 2000000 full >full.tsv
verify full
rc=0
"$finish" "$k" plan 4096 stopped >stopped.tsv 2>stopped.log || rc=$?
[[ $rc == 2 && -s stopped/checkpoint && ! -e stopped/1.dag ]]
RESUME_DIR=stopped "$finish" "$k" plan 2000000 resumed >resumed.tsv 2>resumed.log
verify resumed
n=$(wc -l <stopped/checkpoint)
grep -q "^restored $n choices at depth " resumed.log
head -n "$n" resumed/1.dag | cmp - stopped/checkpoint
for scenario in mismatch malformed truncated extra; do
    mkdir "$scenario"
    cp stopped/{checkpoint,root} "$scenario/"
    if [[ $scenario == mismatch ]]; then
        echo 'x 0' >"$scenario/root"
    elif [[ $scenario == truncated ]]; then
        printf h3h >"$scenario/checkpoint"
    elif [[ $scenario == extra ]]; then
        cat resumed/1.dag >"$scenario/checkpoint"
        echo h3h6 >>"$scenario/checkpoint"
    else
        echo 'a1a1' >"$scenario/checkpoint"
    fi
    rc=0
    RESUME_DIR=$scenario "$finish" "$k" plan 2000000 "bad-$scenario" \
        >"$scenario.tsv" 2>"$scenario.log" || rc=$?
    [[ $rc == 1 && ! -e bad-$scenario/1.dag ]]
done
grep -qx 'checkpoint root mismatch' mismatch.log
grep -qx 'illegal checkpoint move' malformed.log
grep -qx 'truncated checkpoint move' truncated.log
cat full.tsv resumed.tsv resumed.log resumed/verify
