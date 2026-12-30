#!/usr/bin/env bash
# Regenerate 14 White wins and 15 Black wins on the b3 history.
set -euo pipefail
export LC_ALL=C
unset ORDER_MOVE DISCOUNT
[[ $# == 2 ]] || { echo 'usage: discover.sh WEEK_TOOLS NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
gzip -dc "$d/bd1.tsv.gz" >wanted
cut -f1 wanted >keys
[[ $(wc -l <keys) == 14 ]]
while read -r key;do
    "$w/split" "$key" white 970000 14 0 8 next.gaps >>rebuilt 2>>search.csv
    [[ ! -s next.gaps ]]
done <keys
cmp wanted rebuilt
"$w/check" <rebuilt >checked
"$w/bits" <rebuilt |cmp - checked
awk 'NF!=3 || $2!=1 {exit 1} {n+=$3} END{if(NR!=14||n!=1138)exit 1}' checked
gzip -dc "$d/king.tsv.gz" >black-wanted
cut -f1 black-wanted >black-keys
while read -r key;do
    "$w/split" "$key" black 1750000 14 0 8 next.gaps >>black-rebuilt 2>>search.csv
    [[ ! -s next.gaps ]]
done <black-keys
cmp black-wanted black-rebuilt
"$w/check" <black-rebuilt >black-checked
"$w/bits" <black-rebuilt |cmp - black-checked
awk 'NF!=3 || $2!=1 {exit 1} {n+=$3} END{if(NR!=15||n!=2260)exit 1}' black-checked
