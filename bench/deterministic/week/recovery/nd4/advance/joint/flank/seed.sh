#!/usr/bin/env bash
# Reuse the independently checked continuation below each new target.
set -euo pipefail
export LC_ALL=C
umask 077
[[ $# == 4 && $4 =~ ^[0-3]$ ]]
w=$(realpath "$1")
deep=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$3";cd "$3"
cmp "$d/../switch/holes" <(cut -f1 "$d/fresh.tsv")
cut -f1 "$d/fresh.tsv" |"$w/check" --positions |cmp - "$d/fresh.tsv"
awk -v r="$4" '(NR-1)%4==r{print $1}' "$d/fresh.tsv" >keys
awk 'index($1,"xc2c4b8c6")!=1{exit 1}{print substr($1,10)}' keys >tracks
awk 'FILENAME==ARGV[1]{k[$1];next}{for(p in k)if(index($1,p)==1){print;break}}' keys "$deep/selected" >trees
if [[ -s trees ]];then
    "$w/check" <trees >signs
    "$w/bits" <trees |cmp - signs
    "$w/book" checked.db add <trees
fi
"$w/book" checked.db check
while read -r k;do
    mkdir "$k"
    awk -v k="$k" 'index($1,k)==1' "$deep/result/graph" >"$k/black.plan"
    PRIOR_GRAPH=$PWD/$k/black.plan "$w/repair" checked.db "$k" black 0 1 16 1 "$k/initial"
    awk -v k="$k" '$1!=k||$4!=0||$6!=1{exit 1}END{if(NR!=1)exit 1}' "$k/initial/report"
    cat "$k/initial/gaps" >>gaps
done <keys
"$w/check" --positions <gaps >positions
awk 'FILENAME==ARGV[1]{a[$1];next}{for(k in a)if(index($1,k)==1)print}' keys "$d/../switch/deeper.holes" |cmp - gaps
touch PREPARED
