#!/usr/bin/env bash
# Check opt-in reranking with the 39-file resume fixture.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: test-replan.sh PILOT_BUILD NEW_DIRECTORY' >&2; exit 1; }
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
unset PILOT_DEFER_MISSING PILOT_RESET_DEPTH PILOT_RESUME_PREFIX PILOT_RESUME_MOVES
unset PILOT_MERGE PILOT_REPLAN PILOT_REPLAN_QUIET PILOT_GRAFT
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1
mkdir "$2";cd "$2"
mkdir small
ln -s "$bin/finish-small" small/finish
ln -s "$bin/white" small/white
bash "$p/test-resume.sh" "$PWD/small" fixture >fixture.log
export WDL=$PWD/fixture/full
key=$(cut -f1 fixture/manifest)
export PILOT_REPLAN=1 PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=12
for b in finish finish-small;do
    for s in paused late complete;do
        unset PILOT_REPLAN_QUIET
        case $s in
            paused) export PILOT_RESUME_MOVES=$PWD/fixture/paused/unfinished;;
            late) export PILOT_RESUME_MOVES=$PWD/fixture/last;;
            complete) export PILOT_RESUME_MOVES=$PWD/fixture/reference PILOT_REPLAN_QUIET=12;;
        esac
        t=$b-$s
        "$bin/$b" "$key" "$p/example.plan" 10000000 "$t" >"$t.out" 2>"$t.log"
        for v in verify verifybits;do
            "$bin/white/$v" "$t" <fixture/manifest >"$t.$v"
        done
        cmp "$t.verify" "$t.verifybits"
        awk -v k="$key" '$1!=k || $2!=1 || NF!=6{exit 1}END{if(NR!=1)exit 1}' "$t.verify"
        if [[ $s == paused ]];then
            grep -q '^reopening 6 states' "$t.log"
            grep -q '^revised 5 choices' "$t.log"
        fi
        cmp "$t/1.dag" "finish-$s/1.dag"
        cat "$t.log" "$t.out"
    done
done
bad(){
    local rc=0
    "$bin/finish-small" "$key" "$p/example.plan" 100000 "$1" >"$1.out" 2>"$1.log" ||rc=$?
    [[ $rc == 1 && ! -e $1/1.dag ]]
}
PILOT_REPLAN_QUIET=100 bad depth
PILOT_REPLAN=0 bad flag
PILOT_GRAFT=99 bad both
unset PILOT_REPLAN
bad missing
unset PILOT_RESUME_MOVES PILOT_REPLAN_QUIET
PILOT_REPLAN=1 PILOT_RESUME_PREFIX=$PWD/fixture/interrupted/prefix bad prefix
PILOT_GRAFT=99 PILOT_RESUME_PREFIX=$PWD/fixture/interrupted/prefix bad graftprefix
PILOT_GRAFT=99 bad nosource
export PILOT_RESUME_MOVES=$PWD/fixture/reference
PILOT_GRAFT=100 bad graftdepth
PILOT_GRAFT=0 bad graftzero
for b in finish finish-small;do
    for mode in sound tight paused;do
        export PILOT_RESUME_MOVES=$PWD/fixture/reference PILOT_GRAFT=99
        case $mode in
            tight) export PILOT_GRAFT=69;;
            paused) export PILOT_RESUME_MOVES=$PWD/fixture/paused/unfinished;;
        esac
        t=$b-graft-$mode
        "$bin/$b" "$key" "$p/example.plan" 2000000 "$t" >"$t.out" 2>"$t.log"
        case $mode in
            sound) grep -q '^graft inspected 0 changed 0 unresolved 0 root risk 0' "$t.log"
                   cmp "$t/1.dag" fixture/reference;;
            tight) grep -Eq 'root risk 1 descents [1-9]' "$t.log";;
            paused) grep -q 'root risk 1' "$t.log";;
        esac
        for v in verify verifybits;do
            "$bin/white/$v" "$t" <fixture/manifest >"$t.$v"
        done
        cmp "$t.verify" "$t.verifybits"
        cut -f1,2 "$t.verify" |cmp - fixture/manifest
        cmp "$t/1.dag" "finish-graft-$mode/1.dag"
    done
done
touch COMPLETE
