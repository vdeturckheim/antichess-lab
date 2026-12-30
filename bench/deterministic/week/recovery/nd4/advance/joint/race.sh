#!/usr/bin/env bash
# Compare direct signs from the same full FENs. Both runs retain secondary
# results. A CPU search miss keeps its verified subtrees for later use.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0 SCOUT_POLICY=material128
[[ $# == 5 && $4 =~ ^[0-3]$ && ( $5 == cpu || $5 == gpu ) ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
mkdir "$3";cd "$3"
awk -v r="$4" '(NR-1)%4==r' "$d/queue" >keys
"$w/check" --positions <keys|awk '{print $0"\t"($3=="b"?1:-1)}' >tasks
now=$EPOCHREALTIME
if [[ $5 == cpu ]];then
    mkdir partial
    i=0
    while read -r key;do
        ((++i))
        "$w/jobs/split" "$key" black 48600000 16 4 4 "partial/$i.gaps" >"partial/$i.proofs" 2>>search.csv
        awk -v k="$key" '$1==k' "partial/$i.proofs" >>direct
    done <keys
else
    "$w/scout" "$owner" "$w/check" "$w/bits" "$PWD/run" 48600000 <tasks
    cp run/proofs.tsv direct
fi
: >sign
if [[ -s direct ]];then
    "$w/check" <direct >sign
    "$w/bits" <direct |cmp - sign
fi
awk -F '\t' -v t="$now" -v e="$EPOCHREALTIME" '
    FILENAME==ARGV[1]{need[$1]=$3;next}
    !($1 in need)||seen[$1]++{exit 1}
    {n++;hit+=($2==need[$1]);nodes+=$3}
    END{printf "%d\t%d\t%d\t%d\t%.6f\n",length(need),n+0,hit+0,nodes+0,e-t}' tasks sign >result
cat result
touch COMPLETE
