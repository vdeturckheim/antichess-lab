#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
for r in 0 1 2 3;do
    src=$d/rank$r
    zstd -qdc "$src/trees.zst" >trees
    "$w/check" <trees |cmp - "$src/sign"
    "$w/bits" <trees |cmp - "$src/sign"
    cat "$src/sign" >>all.sign
    cat "$src/raw.tsv" "$src/deep.tsv" >>metrics
    awk -v r="$r" '(NR-1)%4==r' "$d/../../roots" |"$w/check" --positions |"$w/expand"|cut -f1|sort >"$r.keys"
    cat "$r.keys" >>shallow
    bash "$d/shortlist.sh" "$src/sign" "$src/raw.tsv" |cut -f1 >>deep
    awk -v r="$r" '{print r,$0}' "$src/times" "$src/deep.time" >>times
done
[[ $(wc -l <shallow) == 232 && $(wc -l <deep) == 34 ]]
"$w/check" --positions <shallow |"$w/expand" |cut -f1 |awk '{print substr($1,1,13)}'|sort |uniq -c >replies
awk -f "$d/score.awk" replies all.sign shallow deep metrics |sort -k1,1n -k2.1,2.9 -k7,7rn -k2,2 >scores
awk '$5!="-"&&$5!="B"&&$5!="W"&&!seen[$1,substr($2,1,9)]++' scores >leaders
awk '{if(NF!=5||$3<=0||$4<=0||$5<=0)exit 1;u+=$4;if($5>m)m=$5}END{if(NR!=16)exit 1;print "user_seconds",u,"peak_process_KiB",m}' times
awk '{s[$2]+=$11}END{for(n in s)printf "budget %d expansions %.0f\n",n,s[n]}' metrics|sort
if [[ -f "$d/scores.tsv" ]];then cmp scores "$d/scores.tsv";fi
cat leaders;touch DONE
