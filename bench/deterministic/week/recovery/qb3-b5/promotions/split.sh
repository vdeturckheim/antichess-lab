#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
cd "$2/more"
test -e COMPLETE
mkdir save;cd save
awk '!$2 {print $1}' ../manifest >roots
j=0
while read -r k;do
 j=$((j+1))
 "$w/jobs/split" "$k" black 48200000 14 5 6 "$j.gaps" >>fresh 2>>measure.csv
 wc -l "$j.gaps"
done <roots
if test -s fresh;then
    awk '!s[$1]++' fresh >trees
    "$w/check" <trees >signs
    "$w/bits" <trees|cmp - signs
else :>trees;fi
cat ../graph *.gaps |"$w/join" --safe >graph
awk '!s[$1]++' trees ../merged >all
JOIN_COUNTER=1 JOIN_SELECT=1 "$w/join" --forest "$(cat ../../key)" graph all arms <../../roots >manifest
"$w/verify-dag" arms <manifest >wins
"$w/verify-dag-bits" arms <manifest |cmp - wins
awk 'NF!=6||$2!=1{exit 1}END{if(!NR)exit 1}' wins
awk '$2{print $1}' manifest |cmp - <(cut -f1 wins)
awk 'NR==FNR{s[$1]=$2;next}$2&&!s[$1]{print "added",substr($1,70)}' ../manifest manifest
touch COMPLETE
