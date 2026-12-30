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
for width in 61 69 77 85 93 101 109 117;do
    head -1 "$d/../remaining" |cut -c1-"$width"
done >roots
"$w/check" --positions <roots |"$w/expand" |cut -f1 |sort -u >choices
"$w/check" --positions <choices |"$w/expand" |cut -f1 |sort -u >responses
awk -v r="$rank" '(NR-1)%4==r' responses >assigned
"$w/check" --positions <assigned |awk '$3!="b"{exit 1}{print $0"\t1"}' >tasks
"$w/scout" "$owner" "$w/check" "$w/bits" gpu 96000,640000,4100000 <tasks >report
"$w/check" <gpu/proofs.tsv >signs
"$w/bits" <gpu/proofs.tsv |cmp - signs
wc -l roots choices responses assigned signs
touch COMPLETE
