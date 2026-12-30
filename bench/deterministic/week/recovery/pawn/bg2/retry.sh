#!/usr/bin/env bash
# Re-run three individual breakthroughs in the supplied trees.
set -euo pipefail
export LC_ALL=C
unset D5_NO_SHARE BISHOP_FILTER WDL WDL_PIECES WITNESS_POOL
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
s=$(realpath "$2")
mkdir "$3"
cd "$3"
i=0
while read -r key slots expanded used nodes sha; do
    i=$((i+1))
    "$s" "$key" white "$slots" 13 10 10 "$i.gaps" >"$i.tsv" 2>"$i.log"
    [[ ! -s $i.gaps ]]
    "$w/check" <"$i.tsv" >"$i.sign"
    "$w/bits" <"$i.tsv"|cmp - "$i.sign"
    printf '%s\t-1\t%s\n' "$key" "$nodes"|cmp - "$i.sign"
    printf '%s  %s.tsv\n' "$sha" "$i"|sha256sum -c -
    printf '%s,%s,%s,1,0\n' "$key" "$expanded" "$used"|cmp - <(tail -1 "$i.log"|cut -d, -f1-5)
done <"$p/trials.tsv"
[[ $i == 3 ]]
