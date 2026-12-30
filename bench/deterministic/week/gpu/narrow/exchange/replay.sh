#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
children(){ "$w/check" --positions |"$w/expand"|cut -f1|sort; }
zstd -qdc "$d/rank2/trees.zst" >trees
"$w/check" <trees >checks
"$w/bits" <trees |cmp - checks
cmp checks "$d/rank2/sign"
awk '$2!=1||NF!=3{exit 1}END{if(NR!=29)exit 1}' checks
mkdir dag
i=0
for f in "$d"/rank?/*.sign;do
    i=$((i+1))
    zstd -qdc "${f%.sign}.zst" >"dag/$i.dag"
    cat "$f" >>expected
done
cut -f1,2 expected >dag/manifest
for v in verify-dag verify-dag-bits;do
    "$w/$v" dag <dag/manifest |cmp - expected
done
awk 'NF!=6||$2!=1{exit 1}END{if(NR!=7)exit 1}' expected
cut -f1 checks expected |sort >proved
root=$(head -1 checks |cut -b1-113)
[[ ${root:65} == g1e2d8c7f2f4c7f4e3f4e7e5f4e5f8d6e5d6g8e7d6e7e8e7 ]]
echo "$root" |children >first
echo "${root}e2d4" |children |cmp - <(echo "${root}e2d4c5d4")
echo "${root}e2d4c5d4" |children >second
[[ $(wc -l <first) == 20 && $(wc -l <second) == 18 ]]
printf '%s\n' "${root}e2d4" "${root}e2d4c5d4d2e2" >open
cat first second |sort >legal
cat proved open |sort |cmp - legal
while read -r k;do echo "$k" |"$w/check" --positions;done <open
touch VERIFIED
