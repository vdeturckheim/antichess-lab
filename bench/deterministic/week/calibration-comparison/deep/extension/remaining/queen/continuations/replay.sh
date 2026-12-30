#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || exit 2
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2";cd "$2"
base=xc2c4b7b5c4b5d7d6g2g4c8g4d1c2g4e2
printf '%s\n' "$base"{c2c7e2b5,c2h7h8h7} |"$w/check" --positions |"$w/expand" |cut -f1 |sort >black
echo "${base}e1e2" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
cut -f1 "$d/../checked.tsv" |sort >known
comm -23 legal known >white
test "$(wc -l <black)" == 9
test "$(wc -l <white)" == 7
for rank in {0..3};do
    r=$d/rank$rank
    awk -v n="$rank" '(FNR-1)%4==n' black white |cmp - <(cut -f1 "$r/split.tsv")
    awk 'NF!=9 || $9!=0{exit 1} $5>0{for(j=1;j<=3;j++)print $1,j}' "$r/split.tsv" >>need
    awk 'NF!=13 || $13!=0 || $5!=0 || $6!=0 || $7<1{exit 1}{print $1,$2}' "$r/repairs.tsv" >>have
    zstd -qdc "$r/wins.zst" >>wins
done
sort need |cmp - <(sort have)
awk '$5==0{print $1}' "$d"/rank*/split.tsv |sort >finished
"$w/check" <wins >sign
"$w/bits" <wins |cmp - sign
awk 'NF!=3 || $2!=1 {exit 1}{print $1}' sign |sort |cmp - finished
awk '{s+=$3}END{print NR,s;if(NR!=3 || s!=279)exit 1}' sign
awk '{s+=$2;t+=$7}END{printf "split %d %.0f %.2f\n",NR,s,t}' "$d"/rank*/split.tsv
awk '{s+=$4;t+=$11;if($2==3)g+=$7}END{print "repair",NR,s,t,g}' "$d"/rank*/repairs.tsv
awk '{s+=$7;n+=$6} END{print "scout",NR,s,n}' "$d"/rank*/cuda.tsv
