#!/usr/bin/env bash
# Regenerate the supplemental trees, one of the DAGs or the safety policy.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
if [[ $# == 4 && $1 == trees ]];then
    w=$(realpath "$2");owner=$(realpath "$3")
    mkdir "$4";cd "$4"
    g++ -std=c++23 -O3 -I"$week/../../.." "$week/b6/reorder/successors.cpp" -o moves
    end=$(cut -f1 "$d/safety/request.tsv")
    export SCOUT_POLICY=counter128 SCOUT_GROUP=0 SCOUT_PARENTS=0
    for nm in a3 kf2;do
        n=149
        if [[ $nm == kf2 ]];then n=157;fi
        echo "${end:0:n}" |./moves 1 |sort >"$nm.queue"
        "$w/scout" "$owner" "$w/check" "$w/bits" "$nm" 300000,2200000,6800000 <"$nm.queue"
        cut -f1 "$d/$nm" |sort >needed
        awk -F'\t' 'FILENAME==ARGV[1]{need[$1];next}$1 in need' needed "$nm/proofs.tsv" >"$nm.json"
        "$w/check" <"$nm.json" >"$nm.sign"
        "$w/bits" <"$nm.json"|cmp - "$nm.sign"
        awk '$2!=1{exit 1}{print $1}' "$nm.sign"|sort|cmp - needed
    done
    exit
fi
[[ $# == 4 && $1 =~ ^(d5|f7|safety)$ ]] || { echo 'usage: generate.sh trees WEEK_TOOLS OWNER OUT or generate.sh d5|f7|safety PILOT POLICY_TOOLS OUT' >&2;exit 2; }
: "${WDL:?provide absolute local WDL paths}"
bin=$(realpath "$2")
policy=$(realpath "$3")
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1 PILOT_PATH_LIMIT=511 PILOT_PRUNE=5 WDL_PIECES=4
unset PILOT_RESUME_MOVES POLICY_PREFIX POLICY_SEED
if [[ $1 == safety ]];then
    key=$(cut -f1 "$d/safety/request.tsv")
    bash "$week/recovery/strike/ten-g3/pilot/run-policy.sh" "$bin" "$policy" "$key" "$4" 4 42000000 26000000 8 14 4
    cmp "$4/verified/policy" "$d/safety/policy"
    exit
fi
mkdir "$4";cd "$4"
key=$(cut -f1 "$d/$1/verify")
if [[ $1 == d5 ]];then slots=92000000;prof=13;else slots=64700000;prof=14;fi
"$bin/pilot" "$key" 4 "$slots" "$prof" 4 >plan
if ! "$bin/finish-small" "$key" plan 135000000 step;then
    test -s step/unfinished
    export PILOT_RESET_DEPTH=28 PILOT_RESUME_MOVES=$PWD/step/unfinished
    "$bin/finish-small" "$key" plan 130000000 built
else mv step built;fi
for v in verify verifybits;do
    printf '%s\t1\n' "$key"|"$bin/white/$v" built|cmp - "$d/$1/verify"
done
zstd -qdc "$d/$1/win.zst" |cmp - built/1.dag
