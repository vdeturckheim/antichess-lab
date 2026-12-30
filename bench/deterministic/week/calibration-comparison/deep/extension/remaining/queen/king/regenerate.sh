#!/usr/bin/env bash
# Recompute the tree inputs with Compact and replay both transposed histories.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: regenerate.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
while read -r k slots profile scale rest;do
    "$w/jobs/split" "$k" white "$slots" "$profile" "$scale" 1 open
    test ! -s open
done <"$d/search" >trees 2>times
cut -d' ' -f1 "$d/search" |cmp - <(cut -f1 trees)
"$w/check" <trees >trees.sign
"$w/bits" <trees |cmp - trees.sign
awk '$2!=1{exit 1}' trees.sign

p=xc2c4b7b5c4b5d7d6g2g4c8g4d1c2g4e2e1e2b8d7c2c7d8c7a2a4c7c1b5b6a7b6g1f3
# No promotions in these input prefixes, so each edge takes four bytes.
combine(){
    awk -F'\t' '{k=$1;while(length(k)>61){k=substr(k,1,length(k)-4);print k}}' "$1" |sort -u >parents
    "$w/combine" parents "$1"
}
combine trees >first
awk -F'\t' -v k="$p" '
    $1==k"a8a4a1a4c1f1h1f1" {print k"c1f1h1f1a8a4a1a4\t"$2}
    $1==k"a8a4a1a4c1d2f3d2" {print k"c1d2f3d2a8a4a1a4\t"$2}
' first >reordered
test "$(wc -l <reordered)" == 2
"$w/check" <reordered >reordered.sign
"$w/bits" <reordered |cmp - reordered.sign
cat trees reordered >leaves
combine leaves >more
for f in stem replies; do
    awk -F'\t' 'NR==FNR{key[$1]=1;next} $1 in key{print}' "$d/$f.tsv" leaves more |sort >actual
    zstd -qdc "$d/$f.zst" |sort |cmp - actual
done

while read -r k slots profile scale rest;do
    "$w/jobs/split" "$k" white "$slots" "$profile" "$scale" 1 open
    test ! -s open
done <"$d/follow.search" >next 2>follow.times
# 12...f6 13.Nf3 Nb8 and 12...Nb8 13.Nf3 f6 have different histories.
awk -F'\t' '$1~/f7f6g1f3d7b8$/{sub(/f7f6g1f3d7b8$/,"d7b8g1f3f7f6",$1);print $1"\t"$2}' trees >>next
sort next >actual
zstd -qdc "$d/follow.zst" |sort |cmp - actual
"$w/check" <actual |cmp - "$d/follow.tsv"
"$w/bits" <actual |cmp - "$d/follow.tsv"
touch VERIFIED
