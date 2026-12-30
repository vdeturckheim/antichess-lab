#!/usr/bin/env bash
# Regenerate the published Black witnesses and verify the two inputs
# needed to reconstruct the 15.e5 ancestor.
set -euo pipefail
export LC_ALL=C WDL_PIECES=0
unset D5_NO_SHARE WITNESS_POOL ORDER_MOVE
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
split=$(realpath "$2")
mkdir "$3"
cd "$3"
source "$d/plans.sh"
mkdir jobs
while read -r wave id history side cap profile scale height pn dn reuse expanded used kept gaps seconds;do
    case "$wave-$id" in
        2-[67]|3-1|3-[345689]|3-1[0124567]|5-19|10-[24]|13-10) ;;
        5-5|5-8|5-10|5-12|5-17|5-18|7-9|7-12|7-13|7-15|7-16|7-1[89]|7-2[012]) ;;
        12-*) if ((id==10||id==27||id==28));then continue;fi ;;
        *) continue ;;
    esac
    j="jobs/$wave-$id"
    "$split" "$history" "$side" "$cap" "$profile" "$scale" "$height" "$j.gaps" >"$j.tsv" 2>"$j.log"
    printf '%s,%s,%s,%s,%s\n' "$history" "$expanded" "$used" "$kept" "$gaps" |
        cmp - <(tail -1 "$j.log"|cut -d, -f1-5)
done <"$d/trials.tsv"
cat jobs/12-{34..51}.tsv jobs/13-10.tsv >pieces
"$w/check" <pieces >piece.sign
"$w/bits" <pieces |cmp - piece.sign
k=${H}${esuffix}e4e5
awk -v r="$k" '{
    if(index($1,r)!=1)exit 1
    key=$1;while(key!=r){key=substr(key,1,length(key)-4);print key}
}' pieces |sort -u >parents
"$w/combine" parents pieces >combined
awk -v k="$k" '$1==k' combined >e5
cat jobs/2-{6,7}.tsv jobs/3-1.tsv jobs/3-{3..6}.tsv jobs/3-{8..12}.tsv jobs/3-{14..17}.tsv jobs/5-19.tsv jobs/10-{2,4}.tsv jobs/12-{1..9}.tsv jobs/12-{11..26}.tsv jobs/12-{29..33}.tsv e5 >output
gzip -dc "$d/black.tsv.gz" |cmp - output
cat jobs/5-{10,12,17,18,5,8}.tsv jobs/7-{9,12,13,15,16,18,19,20,21,22}.tsv |gzip -n9 >white.tmp
cmp <(gzip -dc white.tmp) <(gzip -dc "$d/white.tsv.gz")
bash "$d/replay.sh" "$w" checked
