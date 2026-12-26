#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
p=$( "$d/paths" fen "$start" $1 )
awk -F, -v prefix="$1 " -v dir="$d" '$5=="whitegraph"&&index($4,prefix)==1{
 print dir "/" $1 "/" $2 ".dag",substr($4,length(prefix)+1)
}' "$d"/b[0-9]*/*.csv|LC_ALL=C sort |"$d/join" "$p" >"$2.tmp"
"$d/check-white" "$p" "$2.tmp"
mv "$2.tmp" "$2"
