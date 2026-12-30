#!/usr/bin/env bash
# Assign distinct boards from the replayed mixed cut in round-robin order.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0 SCOUT_POLICY=counter128
[[ $# == 4 && $4 =~ ^[0-3]$ ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
mkdir "$3";cd "$3"
[[ $(wc -l <"$d/queue") == 138 ]]
awk -v r="$4" '(NR-1)%4==r' "$d/queue" >assigned
"$w/check" --positions <assigned|awk '{print $0"\t"($3=="b"?1:-1)}' >tasks
"$w/scout" "$owner" "$w/check" "$w/bits" "$PWD/run" 48000000 <tasks
if [[ -s run/proofs.tsv ]];then
    "$w/check" <run/proofs.tsv >signs
    "$w/bits" <run/proofs.tsv|cmp - signs
    cmp signs run/signs.tsv
fi
wc -l run/proofs.tsv
tail -1 run/rounds.tsv
