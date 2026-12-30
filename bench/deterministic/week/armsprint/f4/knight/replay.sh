#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_TOOLS NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
mapfile -t order <"$d/orders"
base=$(grep 'a5c7$' "$d/../open" |cut -c1-77)
"$w/check" --positions <"$d/orders" |cut -f2 >fen
[[ $(wc -l <fen) == 2 && $(sort -u fen |wc -l) == 1 ]]
zstd -qdc "$d/trees.zst" >trees
"$w/check" <trees >signs
"$w/bits" <trees |cmp - signs
awk '$2!=1{exit 1}END{if(NR!=274)exit 1}' signs
"$w/join" "$base" "$d/paths" trees stage >gaps
[[ ! -f stage/1.dag ]]
awk '$2!="missing"{exit 1}{print $1}' gaps |cmp - "$d/open"
for i in 0 1;do
    k=${order[$i]}
    for p in "$k" "${k}c6c7d5c7";do
        echo "$p" |"$w/check" --positions |"$w/expand" |cut -f1
    done >roots
    "$w/join" --forest "$base" "$d/paths" trees "forest$i" <roots >manifest
    sed "s/^${order[0]}/$k/" "$d/manifest" |cmp - manifest
    "$w/verify-dag" "forest$i" <manifest >checked
    "$w/verify-dag-bits" "forest$i" <manifest |cmp - checked
    sed "s/^${order[0]}/$k/" "$d/verified" |cmp - checked
    awk 'length($1)==109{a+=$2}length($1)==117{b+=$2}
         END{print a,b;if(a!=17 || b!=9 || NR!=35)exit 1}' manifest
done
