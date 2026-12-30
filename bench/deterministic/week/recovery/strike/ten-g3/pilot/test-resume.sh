#!/usr/bin/env bash
# Test two-stage strategy completion without changing the source tables.
set -euo pipefail
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1
unset PILOT_RESUME_PREFIX PILOT_DEFER_MISSING PILOT_RESUME_MOVES PILOT_MERGE
unset PILOT_REPLAN PILOT_REPLAN_QUIET PILOT_GRAFT PILOT_PATH_LIMIT
[[ $# == 2 ]] || { echo 'usage: test-resume.sh PILOT_BIN NEW_DIRECTORY' >&2;exit 1; }
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$p/pin.sh" example full
mkdir some
for f in full/*;do
    [[ ${f#full/} == KNNvK.stbw ]] || ln -s "$(realpath "$f")" some/
done
key=$(head -1 "$p/../ne7/g6.keys")
printf '%s\t1\n' "$key" >manifest
head -1 "$p/sign.tsv" >expected
zstd -qdc "$p/example.zst" >reference
attempt(){
    local trial=$1 status=$2 rc=0
    /usr/bin/time -o "$trial.time" -f '%e\t%M\t%x' "$bin/finish" "$key" "$p/example.plan" \
        "${3:-5000000}" "$trial" >"$trial.out" 2>"$trial.log" || rc=$?
    [[ $rc == "$status" ]]
    if ((rc));then
        [[ ! -e $trial/1.dag ]]
        return
    fi
    cmp "$trial/1.dag" reference
    for tool in verify verifybits;do
        "$bin/white/$tool" "$trial" <manifest |cmp - expected
    done
}
export WDL=$PWD/full
attempt direct 0
PILOT_PATH_LIMIT=1 attempt strictLimit 1
export WDL=$PWD/some
attempt failfast 2
[[ ! -e failfast/unfinished ]]
export PILOT_DEFER_MISSING=1
attempt paused 3
[[ $(grep -cxF '?' paused/unfinished) == 5 ]]
# A checkpoint is not a certificate, even with a certificate filename.
mkdir fake
cp paused/unfinished fake/1.dag
for tool in verify verifybits;do
    if "$bin/white/$tool" fake <manifest >/dev/null 2>&1;then exit 1;fi
done
export WDL=$PWD/full
export PILOT_RESUME_MOVES=$PWD/paused/unfinished
attempt resumed 0
export PILOT_RESUME_MOVES=$PWD/corrupt
head -n -1 paused/unfinished >corrupt
attempt truncated 1
{ cat paused/unfinished;echo '?'; } >corrupt
attempt trailing 1
sed '1s/.*/a1a1/' paused/unfinished >corrupt
attempt illegal 1
# Model an interruption immediately before the final decision. The last
# choice in a valid preorder stream has no later choices to skip.
sed '$s/.*/?/' reference >last
export PILOT_RESUME_MOVES=$PWD/last
attempt late 0
awk 'NR==FNR{n=$1;next} $1>=n{exit 1}' direct.out late.out
unset PILOT_RESUME_MOVES
PILOT_PATH_LIMIT=0 attempt noLimit 1
PILOT_PATH_LIMIT=512 attempt overLimit 1
PILOT_PATH_LIMIT=1 attempt shallow 3
grep -Fxq '?' shallow/unfinished
cp shallow/unfinished fake/1.dag
for tool in verify verifybits;do
    if "$bin/white/$tool" fake <manifest >/dev/null 2>&1;then exit 1;fi
done
PILOT_RESUME_MOVES=$PWD/shallow/unfinished attempt deeper 0
attempt interrupted 2 5000
[[ -s interrupted/prefix && ! -e interrupted/unfinished ]]
export PILOT_RESUME_PREFIX=$PWD/interrupted/prefix
attempt prefix 0
export PILOT_RESUME_PREFIX=$PWD/corrupt
attempt badprefix 1
export PILOT_RESUME_MOVES=$PWD/last
attempt ambiguous 1
cat direct.out paused.log resumed.log resumed.out late.log late.out
printf 'trial\tsteps\tstates\tchoices\tseconds\tpeak_KiB\n' >timings.tsv
for t in direct resumed late prefix;do
    paste "$t.out" "$t.time" |awk -v t="$t" 'BEGIN{OFS="\t"}{print t,$1,$3,$4,$6,$7}' >>timings.tsv
done
touch COMPLETE
