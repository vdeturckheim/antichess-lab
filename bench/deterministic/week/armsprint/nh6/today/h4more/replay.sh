#!/usr/bin/env bash
# Validate the earlier attack, then independently verify each non-loss claim.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../../..")}
repo=$(realpath "$week/../../..")
prior=$d/../finalreply/rh4
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
bash "$prior/check.sh" "$w" baseline >lost
k=$(cat "$prior/key")
zstd -dc "$d/white.zst" >fresh
"$w/check" <fresh >positive
"$w/bits" <fresh|cmp - positive
cmp "$d/white.tsv" positive
awk '$2!=1{exit 1}END{if(NR!=7)exit 1}' positive
cut -f1 positive|sort -cu
awk -v k="$k" 'FILENAME==ARGV[1]{missing[$1]++;next}
{if(!(substr($1,length(k)+1,4) in missing))print $1}' lost baseline/all >selected
comm -23 selected baseline/found >open
cut -d, -f1 "$d/split.csv"|cmp - open
comm -23 <(cut -f1 positive) open >outside
[[ ! -s outside ]]
for tool in mail bits;do
    "${CXX:-g++}" -O3 -std=c++23 -I"$repo" "$week/recovery/strike/nxh3/kd8/$tool.cpp" -o "$tool"
done
: >held
while read -r id;do
    [[ "$id" =~ ^[a-h][1-8][a-h][1-8][a-h][1-8][a-h][1-8]$ ]]
    src=$d/$id
    key=$k$id
    grep -Fxq "$key" open
    awk -v key="$key" '$1!=key||$2!="black"||$3!=-1{exit 1}END{if(NR!=1)exit 1}' "$src/request.tsv"
    zstd -dc "$src/policy.zst" >policy
    for tool in mail bits;do
        "./$tool" "$key" black <policy |cmp - "$src/stats"
    done
    echo "${id:0:4}" >>held
done <"$d/policies"
comm -23 <(cut -f1 baseline/choices|sed "s/^$k//"|sort) <(cat held lost|sort -u) >remaining
echo "White moves still unclassified by this sample"
cat remaining
