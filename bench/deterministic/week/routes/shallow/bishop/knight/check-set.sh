#!/usr/bin/env bash
set -euo pipefail
[[ $# == 4 ]] || { echo "usage: check-set.sh SET RANKS WHITE_TOOLS NEW_DIRECTORY" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
id=$1
r=$(realpath "$2")
v=$(realpath "$3")
mkdir "$4"
cd "$4"
mkdir bins
i=0
while read -r label key _; do
   i=$((i+1))
   printf '%s\t1\t0\n' "$key" >>manifest
   zstd -qdc "$d/$label.zst" | "$r" decode white "$key" >"bins/$i.dag" 2>>size
done <"$d/$id.tsv"
test "$i" -gt 0
"$v/verify" bins <manifest >verified
"$v/verifybits" bins <manifest |cmp - verified
cut -f2- "$d/$id.tsv" |cmp - verified
