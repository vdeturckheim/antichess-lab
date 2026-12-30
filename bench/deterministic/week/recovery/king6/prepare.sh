#!/usr/bin/env bash
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
out=$(realpath -m "$2")
rank=$3
[[ $rank =~ ^[0-3]$ ]]
mkdir "$out"
cd "$out"
[[ $(sort -u "$p/assign"|wc -l) == 12 ]]
awk -v r="$rank" 'int((NR-1)/3)==r' "$p/assign" >assigned
[[ $(wc -l <assigned) == 3 ]]
"$w/check" --positions <assigned >positions
awk '$3!="b"{exit 1}' positions
cut -c10- assigned >tracks
zstd -qdc "$p/rank$rank.zst" >trees
"$w/check" <trees >sign
"$w/bits" <trees |cmp - sign
awk 'NR==FNR{a[$1];next}{n=0;for(k in a)if(index($1,k)==1)n++;if(n!=1)exit 1}' assigned sign
"$w/book" checked.db add <trees
"$w/book" checked.db check
while read -r k;do
    mkdir "$k"
    awk -v k="$k" 'index($1,k)==1{print $1,0}' sign >"$k/black.plan"
    [[ -s $k/black.plan ]]
    PRIOR_GRAPH="$k/black.plan" "$w/repair" checked.db "$k" black 0 1 16 "$(($(date +%s)+90))" "$k/initial"
    cat "$k/initial/report"
done <assigned
awk '{n+=$3}END{print NR,n}' sign
touch PREPARED
