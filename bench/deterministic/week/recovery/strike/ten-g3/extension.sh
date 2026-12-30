#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
unset WITNESS_POOL D5_NO_SHARE
p=$(cd "$(dirname "$0")" && pwd)
export w=$(realpath "$1") solver=$(realpath "$2") out=$(realpath -m "$3")
mkdir "$out"
while read -r tag k side slots profile scale cut rest;do
    [[ "$tag" != series ]] || continue
    "$solver" "$k" "$side" "$slots" "$profile" "$scale" "$cut" "$out/$k.gaps" >"$out/$k.rows" 2>"$out/$k.log"
done <"$p/extension.tsv"
cat "$out"/*.rows >"$out/input"
v14=$(cat "$p/root")g5d2e1d2d7c6a1a2c6b6f1h3b6b5c4b5
v16=${v14}e6e5h3c8a8c8b5b6
v17=${v16}a7b6g1h3
printf '%s\n' "$v14" "$v16" "$v17" |"$w/check" --positions |"$w/expand" |cut -f1 >"$out/legal"
awk -v r="$v14" '
index($1,r)==1 {k=$1;while(length(k)>length(r)){k=substr(k,1,length(k)-4); print k}}' "$out/input" |sort -u >"$out/parents"
"$w/combine" "$out/parents" "$out/input" >"$out/assembled"
cat "$out/input" "$out/assembled" |awk 'NR==FNR{ask[$1];next}($1 in ask){print $0;delete ask[$1]}' "$out/legal" - |sort >"$out/selected"
"$w/check" <"$out/selected" >"$out/sign"
"$w/bits" <"$out/selected" |cmp - "$out/sign"
zstd -qdc "$p/extension.zst" |cmp - "$out/selected"
