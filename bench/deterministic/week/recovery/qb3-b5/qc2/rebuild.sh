#!/usr/bin/env bash
# Rerun the selected White answers only. Each answer is a hint.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: rebuild.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
i=0
while read -r k; do
    i=$((i+1))
    "$w/jobs/split" "$k" white 260000 14 6 1 "$i.gaps" >"$i.proof" 2>>search.csv
    test ! -s "$i.gaps"
    awk -v k="$k" '$1!=k{exit 1} END{if(NR!=1)exit 1}' "$i.proof"
    cat "$i.proof" >>children
done <"$d/requests"
test "$i" = 61
cut -f1 "$d/counters.sign" >parents
"$w/combine" parents children >rebuilt
zstd -qdc "$d/counters.zst" |cmp - rebuilt
"$w/check" <rebuilt >sign
"$w/bits" <rebuilt |cmp - sign
cmp sign "$d/counters.sign"
