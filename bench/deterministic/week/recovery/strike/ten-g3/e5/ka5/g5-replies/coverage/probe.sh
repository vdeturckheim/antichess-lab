#!/usr/bin/env bash
# One move from each branch in turn. Each White reply has a full budget.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0 SCOUT_POLICY=counter128
[[ $# == 4 && $4 =~ ^[0-3]$ ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
mkdir "$3";cd "$3"
key=$(cat "$d/../../root")g3g4a5b4c3b4h8d8g4g5
echo "$key"|"$w/check" --positions|"$w/expand"|cut -f1|sort >legal
comm -13 legal "$d/remaining"|cmp - /dev/null
[[ $(sort -u "$d/remaining"|wc -l) == 12 ]]
"$w/check" --positions <"$d/remaining"|"$w/expand"|cut -f1|sort >children
[[ $(wc -l <children) == 173 ]]
awk '{k=substr($1,1,153);print ++n[k],$1}' children|sort -k1,1n -k2,2|awk -v r="$4" '(NR-1)%4==r{print $2}' >assigned
"$w/check" --positions <assigned|awk '$3!="b"{exit 1}{print $0"\t-1"}' >tasks
"$w/scout" "$owner" "$w/check" "$w/bits" "$PWD/gpu" 10400000 <tasks
if [[ -s gpu/proofs.tsv ]];then
    "$w/check" <gpu/proofs.tsv >signs
    "$w/bits" <gpu/proofs.tsv|cmp - signs
    cmp signs gpu/signs.tsv
fi
wc -l assigned gpu/proofs.tsv
cat gpu/rounds.tsv
