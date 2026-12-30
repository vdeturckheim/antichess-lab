#!/usr/bin/env bash
# Reuse the full set of valid partial results from one measured rank.
set -euo pipefail
export LC_ALL=C
umask 077
unset REPAIR_EXPORT PRIOR_GRAPH NOMINATIONS
[[ $# == 4 && $4 =~ ^[0-3]$ ]]
w=$(realpath "$1")
trials=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$3";cd "$3"
awk -v r="$4" '(NR-1)%4==r' "$d/queue" >keys
cmp keys "$trials/keys"
# CPU and GPU can submit the same history. Keep a single compact row,
# then replay the chosen witness with both implementations.
awk '!($1 in rows)||length($0)<length(rows[$1]){rows[$1]=$0}
     END{for(k in rows)print rows[k]}' \
    "$trials"/{partial,batch/all,batch/parents2,end/native,end/device,end/decided,end/solved} |sort >trees
"$w/check" <trees >signs
"$w/bits" <trees |cmp - signs
"$w/book" checked.db add <trees
"$w/book" checked.db check
awk 'index($1,"xc2c4b8c6")!=1{exit 1}{print substr($1,10)}' keys >tracks
cat "$trials"/{signs,deferred} |awk '{print $1,0}' >paths
while read -r k;do
    mkdir "$k"
    awk -v k="$k" 'BEGIN{print k,1} index($1,k)==1{print}' paths >"$k/black.plan"
    PRIOR_GRAPH=$PWD/$k/black.plan "$w/repair" checked.db "$k" black 0 1 16 1 "$k/initial"
    cat "$k/initial/report" >>reports
    if [[ -s $k/initial/win.tsv ]];then
        "$w/check" <"$k/initial/win.tsv" >"$k/initial/sign"
        "$w/bits" <"$k/initial/win.tsv" |cmp - "$k/initial/sign"
        gzip -nc "$k/initial/win.tsv" >"$k/verdict.gz"
    fi
done <keys
awk '{solved+=($4!=0);gaps+=$6}END{print NR,solved,gaps}' reports
touch PREPARED
