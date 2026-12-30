#!/usr/bin/env bash
# Recover six exact histories and check the entire Black strategy on each.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 || $# == 3 ]] || { echo 'usage: bash replay.sh WEEK_BIN NEW_DIR [PILOT_BIN]' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
if [[ $# == 3 ]];then bin=$(realpath "$3");fi
shared=
if [[ -n ${SHARED_VERIFY:-} ]];then shared=$(realpath "$SHARED_VERIFY");fi
mkdir -- "$2"
cd "$2"
p=$week/recovery/strike/ten-g3/pilot
"${CXX:-g++}" -O3 -std=c++23 -I"$repo" "$p/ranks.cpp" -o ranks
"${CXX:-g++}" -O3 -std=c++23 -I"$repo" "$d/../routes.cpp" -o routes
./routes <"$d/../../open.txt" >paths 2>earlier
awk 'NR<=6 {print $1 (NR<=3?"c1c2":"d1c2")}' paths >keys
[[ $(sort -u keys |wc -l) == 6 ]]
key=$(head -1 keys)
[[ "$key" == "$(cut -f1 "$d/reference")" ]]
"$w/check" --positions <keys >positions
[[ $(cut -f2 positions|sort -u|wc -l) == 1 ]]
"$w/expand" <positions >legal
awk '{print $1 "b3c2"}' keys|sort |cmp - <(cut -f1 legal|sort)
zstd -qdc "$d/strategy.zst" | ./ranks decode black "$key" >1.dag
for i in 2 3 4 5 6; do ln 1.dag "$i.dag";done
awk '{print $1 "\t1"}' keys >list
paste keys <(for i in 1 2 3 4 5 6;do cut -f2- "$d/reference";done) >expected
mkdir bad
{ echo b3b2;tail -n +2 1.dag; } >bad/1.dag
head -1 list >bad/list
if [[ -n ${shared:-} ]];then
    bash "$week/bridge/transpositions/check.sh" "$shared" black 1.dag <keys |cmp - expected
fi
for v in verify-dag verify-dag-bits; do
    if [[ -z ${shared:-} ]];then
        "$w/$v" . <list >"$v"
        cmp expected "$v"
    fi
    if "$w/$v" bad <bad/list >bad/"$v" 2>bad/"$v".err; then
        echo "accepted illegal quiet move" >&2;exit 1
    fi
done
echo "PASS 6 Black strategies after 17.Kc2 and two rejected quiet pawn moves"
if [[ $# == 3 ]];then
    export PILOT_SIGN=-1 PILOT_SIDE=black PILOT_PRUNE=6 WDL_PIECES=4
    export PILOT_RESET_DEPTH=14 PILOT_PATH_LIMIT=511 PILOT_DEFER_MISSING=1
    "$bin/pilot" "${key}b3c2" 4 17400000 16 3 >fresh 2>fresh.log
    zstd -qdc "$d/plan.zst" |cmp - fresh
    "$bin/finish" "${key}b3c2" fresh 135000000 built >stats
    { echo b3c2;cat built/1.dag; } |cmp - 1.dag
    echo "PASS identical proposal and completed moves"
fi
