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
case $rank in
    0) awk 'substr($1,58,4)=="c4c5"{print $1}' "$p/../knight6/gaps.tsv" >assigned
       zstd -qdc "$p/rooks.zst" "$p/extra.zst" >trees
       expect=3;;
    1) cp "$p/../forcing/qb3/deeper/open.keys" assigned
       expect=5;;
    2) cp "$p/../queenside/open.keys" assigned
       expect=8;;
    3) awk 'substr($1,58,4)=="a2a1"{print substr($1,1,77)}' "$p/../knight6/gaps.tsv" |sort -u >assigned
       zstd -qdc "$p/../knight6/evidence.zst" |awk 'NR==FNR{k[$1];next}substr($1,1,77) in k' assigned - >trees
       expect=2;;
esac
[[ $(sort -u assigned|wc -l) == "$expect" ]]
"$w/check" --positions <assigned >positions
awk '$3!="b"||substr($1,1,9)!="xc2c4b8c6"{exit 1}' positions
cut -c10- assigned >tracks
touch sign
if [[ -s trees ]];then
    "$w/check" <trees >sign
    "$w/bits" <trees |cmp - sign
    "$w/book" checked.db add <trees
fi
"$w/book" checked.db check
while read -r k;do
    mkdir "$k"
    awk -v k="$k" 'index($1,k)==1{print $1,0}' sign >"$k/black.plan"
    if [[ $rank == 3 ]];then
        awk -v root="$k" 'index($1,root)==1{print $1,0}' "$p/../knight6/gaps.tsv" >>"$k/black.plan"
    fi
    if [[ ! -s $k/black.plan ]];then echo "$k 0" >"$k/black.plan";fi
    PRIOR_GRAPH="$k/black.plan" "$w/repair" checked.db "$k" black 0 1 16 "$(($(date +%s)+90))" "$k/initial"
    cat "$k/initial/report"
done <assigned
awk '{n+=$3}END{print NR,n}' sign
touch PREPARED
