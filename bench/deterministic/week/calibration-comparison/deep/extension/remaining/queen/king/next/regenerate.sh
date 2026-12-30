#!/usr/bin/env bash
# Run only the CPU leaf searches for ...Nb8 through 14.Nxg5.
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
# Stop at Black's 13th move. All input prefixes here predate any promotion.
awk -F'\t' '{k=$1;while(length(k)>105){k=substr(k,1,length(k)-4);print k}}' trees |sort -u >parents
"$w/combine" parents trees >higher
awk -F'\t' 'NR==FNR{want[$1]=1;next} $1 in want' "$d/base.tsv" trees higher |sort >actual
zstd -qdc "$d/base.zst" |cmp - actual
"$w/check" <actual |cmp - "$d/base.tsv"
"$w/bits" <actual |cmp - "$d/base.tsv"
touch VERIFIED
