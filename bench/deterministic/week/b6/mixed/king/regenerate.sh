#!/usr/bin/env bash
# Recreate only the signed finite trees at the selected positions, on CPU.
set -euo pipefail
export LC_ALL=C
unset ORDER_MOVE DISCOUNT
[[ $# == 2 ]] || { echo "usage: regenerate.sh SHORTCUT-BIN NEW-DIR" >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
gzip -dc "$d/a7.gz" >a7
gzip -dc "$d/be2.gz" >be2
awk -F '"' 'BEGIN{OFS="\t"}
    {split($1,a,"\t");key=a[1];m=substr(key,138)}
    m=="a3b5"||m=="h2h3"||m=="f2f3"{print "direct",key,"black",6400000,14,0;next}
    m=="a3c4"{print "child",key $10,"white",2750000,13,4;next}
    {print "child",key $10,"white",89000,14,0}' a7 >search.tsv
awk -v OFS='\t' 'length($1)==174{print "branch",$1,"black",1400000,14,0;next}
    length($1)==182{print "branch",$1,"black",5400000,13,4;next}
    {exit 1}' be2 >>search.tsv
gzip -dc "$d/twins.gz" >twins
awk -v OFS="\t" '{print "pair",$1,"black",710000,14,0}' twins >>search.tsv
while read -r kind key side slots profile scale;do
    "$w/split" "$key" "$side" "$slots" "$profile" "$scale" 8 next.gaps >next 2>>raw.csv
    awk -F'\t' -v key="$key" '$1==key{print;found++} END{if(found!=1)exit 1}' next >>"$kind"
done <search.tsv
awk '$1=="child"{print substr($2,1,141)}' search.tsv >parents
"$w/combine" parents child >joined
cat direct joined|sort|cmp - a7
sort branch|cmp - be2
sort pair|cmp - twins
cat a7 be2 twins >all
"$w/check" <all >verified
"$w/bits" <all|cmp - verified
