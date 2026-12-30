#!/usr/bin/env bash
# Retest the direct GPU misses with a second policy and larger budget.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0 SCOUT_POLICY=negamax128
[[ $# == 5 && $5 =~ ^[0-3]$ ]]
w=$(realpath "$1")
owner=$(realpath "$2")
left=$(realpath "$3")
mkdir "$4";cd "$4"
[[ $(wc -l <"$left") == 62 ]]
awk -v r="$5" '(NR-1)%4==r' "$left" >assigned
"$w/check" --positions <assigned|awk '$3!="b"{exit 1}{print $0"\t-1"}' >tasks
"$w/scout" "$owner" "$w/check" "$w/bits" "$PWD/run" 40500000 <tasks
if [[ -s run/proofs.tsv ]];then
    "$w/check" <run/proofs.tsv >signs
    "$w/bits" <run/proofs.tsv|cmp - signs
    cmp signs run/signs.tsv
fi
cat run/rounds.tsv
