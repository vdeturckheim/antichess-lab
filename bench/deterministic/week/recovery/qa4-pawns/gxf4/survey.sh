#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
[[ $# == 5 && $3 =~ ^[0-3]$ ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
pilot=$(realpath "$2")
rank=$3
owner=$(realpath "$5")
k=$(head -1 "$d/../remaining")
mkdir "$4";cd "$4"
echo "$k"|"$w/check" --positions|"$w/expand"|cut -f1|sort >black
"$w/check" --positions <black|"$w/expand"|cut -f1|sort >white
test "$(wc -l <white)" = 192
awk -v r="$rank" '(NR-1)%4==r' white >assigned
"$w/check" --positions <assigned |awk '$3!="b"{exit 1}{print $0"\t1"}' >tasks
(
    export SCOUT_PARENTS=0 SCOUT_POLICY=negamax128
    "$w/scout" "$owner" "$w/check" "$w/bits" gpu 96000,640000,4100000 <tasks >gpu.log
    "$w/check" <gpu/proofs.tsv >signs
    "$w/bits" <gpu/proofs.tsv|cmp - signs
    touch GPU_OK
) &
gpu=$!
s=$EPOCHREALTIME
while read -r key;do
    m=${key:141}
    rc=0
    "$pilot/pilot" "$key" 5 1630000 14 5 >"$m.plan" 2>"$m.log" ||rc=$?
    printf '%s\t%s\t%s\n' "$key" "$rc" "$(head -1 "$m.log")" >>stats
done <assigned
awk -v s="$s" -v e="$EPOCHREALTIME" 'BEGIN{print e-s}' >pilot.seconds
wait "$gpu"
touch COMPLETE
