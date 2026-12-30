#!/usr/bin/env bash
# Validate the incremental Black strategies after replay of the baseline.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_TOOLS BASELINE_REPLAY NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
base=$(realpath "$2")
cmp "$base/missing" "$d/../open.tsv"
cmp "$base/signs" "$d/../expected.sign"
cmp "$base/counts" "$d/../expected"
mkdir "$3"
cd "$3"
mkdir dag
cut -f1 "$base/missing" |sort -u >before
i=0
for f in "$d"/wins/*.zst;do
    key=${f##*/}
    key=${key%.zst}
    grep -Fxq "$key" before
    ((++i))
    zstd -dq -c "$f" >"dag/$i.dag"
    printf '%s\t1\n' "$key" >>manifest
    if [[ "$key" == *b8a6a4a6c8a6* ]];then
        alt=${key/b8a6a4a6c8a6/c8a6a4a6b8a6}
        grep -Fxq "$alt" before
        ln "dag/$i.dag" "dag/$((i+1)).dag"
        ((++i))
        printf '%s\t1\n' "$alt" >>manifest
    fi
done
"$w/verify-dag" dag <manifest >signed
"$w/verify-dag-bits" dag <manifest |cmp - signed
cut -f1 manifest |cmp - <(cut -f1 signed)
awk 'NF!=6 || $2!=1 || seen[$1]++ {exit 1}' signed
sort signed |cmp - "$d/signed"
comm -23 before <(cut -f1 signed|sort) >remaining
cmp "$d/remaining" remaining
awk '{n[substr($1,22,4)]++}END{for(k in n) print k,n[k]}' remaining|sort
