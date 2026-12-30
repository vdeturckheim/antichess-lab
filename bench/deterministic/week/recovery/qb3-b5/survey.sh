#!/usr/bin/env bash
# Exhaust the immediate White replies before spending more on a Black choice.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0 SCOUT_POLICY=negamax128
[[ $# == 4 && $2 =~ ^[0-3]$ ]]
w=$(realpath "$1")
rank=$2
d=$(cd "$(dirname "$0")" && pwd)
owner=$(realpath "$4")
mkdir "$3";cd "$3"
head -6 "$d/initial"|cut -c1-37|"$w/check" --positions |"$w/expand"|cut -f1|sort -u >choices
"$w/check" --positions <choices|"$w/expand"|cut -f1|sort -u >responses
awk -v r="$rank" '(NR-1)%4==r{print NR,$1}' responses >assigned
cut -d' ' -f2 assigned |"$w/check" --positions |awk '$3!="b"{exit 1}{print $0"\t1"}' >tasks
(
   "$w/scout" "$owner" "$w/check" "$w/bits" gpu 256000,2100000,12100000 <tasks >report
   "$w/check" <gpu/proofs.tsv >gsigns
   "$w/bits" <gpu/proofs.tsv |cmp - gsigns
   touch GPU_OK
) &
gpu=$!
while read -r n key;do
    "$w/jobs/split" "$key" black 26600000 14 6 4 "$n.gaps" >"$n.trees" 2>>cpu.csv
    : >"$n.signs"
    if [[ -s $n.trees ]];then
        "$w/check" <"$n.trees" >"$n.signs"
        "$w/bits" <"$n.trees" |cmp - "$n.signs"
    else
        test -s "$n.gaps"
    fi
    printf '%s\t%s\t%s\t%s\n' "$n" "$key" "$(wc -l <"$n.signs")" "$(wc -l <"$n.gaps")" >>stats
done <assigned
wait "$gpu"
touch COMPLETE
