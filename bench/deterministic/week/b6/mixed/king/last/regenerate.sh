#!/usr/bin/env bash
# Rebuild the selected trees on one CPU without a tablebase.
set -euo pipefail
export LC_ALL=C
unset ORDER_MOVE DISCOUNT
[[ $# == 2 ]] || { echo "usage: regenerate.sh SHORTCUT-BIN NEW-DIR" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
gzip -dc "$d/proofs.gz" >trees
awk -F '"' 'BEGIN{OFS="\t"} {split($1,a,"\t");k=a[1]}
 length(k)==149{print "root",k,3100000,13,4;next}
 length(k)==161{print "direct",k,7350000,13,4;next}
 length(k)==165{if(substr(k,158)=="d5d4b3b4")print "root",k,6930000,13,4;
 else print "root",k,260000,14,0;next}
 {exit 1}' trees >jobs
while read -r kind key slots profile scale;do
    side=black
    if [[ $kind == direct ]];then side=white;fi
    "$w/split" "$key" "$side" "$slots" "$profile" "$scale" 8 unresolved >tmp 2>>times
    awk -v k="$key" '$1==k{print;n++}END{if(n!=1)exit 1}' tmp >>"$kind"
done <jobs
cat root direct|sort|cmp - trees
"$w/check" <trees >checked
"$w/bits" <trees |cmp - checked
