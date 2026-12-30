#!/usr/bin/env bash
# Check every alternative against the recorded proof for that literal key.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 || $# == 3 ]] || { echo 'usage: replay.sh TOOLS NEW_DIRECTORY [WIN.tsv]' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../..")
w=$(realpath "$1")
if [[ $# == 3 ]];then supply=$(realpath "$3");fi
mkdir "$2";cd "$2"
g++ -std=c++23 -O3 -I"$repo" "$d/routes.cpp" -o routes
./routes <"$d/../open.txt" >paths 2>needed
sort -cu needed
gzip -dc "$d/../siblings.tsv.gz" |awk -F'\t' 'length($1)<=89' >early
for r in 0 1 2 3;do zstd -qdc "$d/rank$r/trees.zst";done >added
cat early added >all
cut -f1 all|sort |cmp - needed
"$w/check" <all >checked
"$w/bits" <all |cmp - checked
awk 'NF!=3||$2!=1{exit 1}{n+=$3}END{if(!NR)exit 1;print "Covered",NR,n}' checked
awk 'FILENAME==ARGV[1]{seen[$1];next}$1 in seen{n++;s+=$3}END{print "Additional",n,s}' added checked
# Classify the last route separately. Never count it as an open win.
dropped=$(cat "$d/counter/entry")
tail -1 paths |cut -f1 |cmp - <(echo "$dropped")
mkdir deny
printf '%s\t1\n' "$dropped" >deny/manifest
zstd -qdc "$d/counter/win.zst" >deny/1.dag
for tool in verify-dag verify-dag-bits;do
    "$w/$tool" deny <deny/manifest |cmp - "$d/counter/verify"
done
awk 'NF!=6 || $2!=-1 || $4!=639305 {exit 1}END{if(NR!=1)exit 1}' "$d/counter/verify"
head -n -1 paths >pending
cut -f2 pending |sort -u >boards
test "$(wc -l <boards)" == 3
# Independently rediscover the key knight reply without table hints.
k=$(cat "$d/rank2/entry")
"$w/jobs/split" "$k" white 4000000 14 5 9 direct.gaps >direct.trees 2>direct.log
test ! -s direct.gaps
"$w/check" <direct.trees >direct.sign
"$w/bits" <direct.trees |cmp - direct.sign
awk -v k="$k" '$1!=k || $2!=1||$3!=9268{exit 1}END{if(NR!=1)exit 1}' direct.sign
cat direct.sign
if [[ $# == 3 ]];then
    # A verified result at any one target can close the entire subtree.
    awk 'FILENAME==ARGV[1]{p[$1];next} !($1 in p){exit 1}END{if(FNR!=1)exit 1}' pending "$supply"
    "$w/check" <"$supply" >supply.sign
    "$w/bits" <"$supply" |cmp - supply.sign
    awk 'NF!=3||$2!=1{exit 1}END{if(NR!=1)exit 1}' supply.sign
    key=$(cut -f1 supply.sign)
    for ((n=25;n<129;n+=4));do echo "${key:0:n}";done >parents
    cat all "$supply" >combined
    "$w/combine" parents combined |awk -F'\t' -v k="${key:0:25}" '$1==k' >candidate
    "$w/check" <candidate >parent.sign
    "$w/bits" <candidate |cmp - parent.sign
    awk 'NF!=3||$2!=1{exit 1}END{if(NR!=1)exit 1}' parent.sign
    mv candidate verified.tsv
fi
