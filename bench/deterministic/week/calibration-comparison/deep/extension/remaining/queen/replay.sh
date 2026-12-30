#!/usr/bin/env bash
# Recreate all choices from the prefix and check every successful search.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 || $# == 3 ]] || exit 2
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
if [[ $# == 3 ]];then d=$(realpath "$3");fi
mkdir "$2";cd "$2"
base=xc2c4b7b5c4b5d7d6g2g4
for move in c8g4 g4e2;do
    if [[ $move == g4e2 ]];then base=${base}d1c2;fi
    echo "$base" |"$w/check" --positions |"$w/expand" |cut -f1 |cmp - <(echo "$base$move")
    base=$base$move
done
echo "$base" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >parents
test "$(wc -l <parents)" == 5
"$w/check" --positions <parents |"$w/expand" |cut -f1 |sort >legal
test "$(wc -l <legal)" == 69
for r in {0..3};do
    src=$d/rank$r
    awk -v r="$r" '(NR-1)%4==r' legal >pending
    for label in scores counter128 material128 bands128 negamax128 last;do
        awk -v x="$label" '$1==x{print $2}' "$src/scores.tsv" |cmp - pending
        awk -v x="$label" '$1==x&&$6==1{print $2}' "$src/scores.tsv" >>gpu
        awk -v x="$label" '$1==x{if($6!=0 && $6!=1)exit 1;if(!$6)print $2}' "$src/scores.tsv" >pending
    done
    awk 'NF!=16 || $2!=14100000||$3!=16||$4!=4||$5!=0{exit 1}{print $1}' "$src/raw" |cmp - pending
    awk '$10==1{print $1}' "$src/raw" >>cpu
    zstd -qdc "$src/trees.zst" >>trees
done
"$w/check" <trees >checked
"$w/bits" <trees |cmp - checked
awk 'NF!=3 || $2!=1 || seen[$1]++{exit 1}{print $1}' checked |sort >won
cat gpu cpu |sort |cmp - won
comm -23 legal won >open
cat won open |sort |cmp - legal
awk 'NR==FNR{a[$1]=1;next}{p=substr($1,1,length($1)-4);l[p]++;if($1 in a)w[p]++}
    END{for(p in l)print substr(p,length(p)-3),0+w[p],l[p]}' won legal |sort >summary
cat summary
if [[ -f $d/checked.tsv ]];then cmp checked "$d/checked.tsv";fi
touch VERIFIED
