#!/usr/bin/env bash
# Exhaust the immediate White replies before spending more on a Black choice.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0 SCOUT_POLICY=counter128
[[ $# == 4 && $2 =~ ^[0-3]$ ]]
w=$(realpath "$1")
rank=$2
d=$(cd "$(dirname "$0")" && pwd)
owner=$(realpath "$4")
mkdir "$3";cd "$3"
cut -c1-53 "$d/../keys" |sort -u >roots
k=xc2c4b8c6d1b3b7b5b3b5c6b4b5d7b4a2a1a2
echo "$k"|"$w/check" --positions |"$w/expand"|cut -f1 |"$w/check" --positions |"$w/expand"|cut -f1 >>roots
test "$(wc -l <roots)" = 5
"$w/check" --positions <roots |"$w/expand" |cut -f1 |sort -u >choices
"$w/check" --positions <choices |"$w/expand" |cut -f1 |sort -u >responses
awk -v r="$rank" '(NR-1)%4==r' responses >assigned
"$w/check" --positions <assigned |awk '$3!="b"{exit 1}{print $0"\t1"}' >tasks
"$w/scout" "$owner" "$w/check" "$w/bits" gpu 96000,640000,4100000 <tasks >report
"$w/check" <gpu/proofs.tsv >signs
"$w/bits" <gpu/proofs.tsv |cmp - signs
wc -l roots choices responses assigned signs
touch COMPLETE
