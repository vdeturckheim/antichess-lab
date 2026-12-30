#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?path to week tools}")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
q=$(cat "$d/root")
k=${q}d7e8e2c1
i=0
while read -r key side slots profile scale depth;do
    i=$((i+1))
    "$w/jobs/split" "$key" "$side" "$slots" "$profile" "$scale" "$depth" "$t/$i.gaps" >"$t/$i.tsv"
done <"$d/jobs"
test "$i" = 32
cat "$t/6.tsv" "$t/7.tsv" >"$t/cover"
"$w/book" "$t/private.db" add <"$t/cover"
awk '{print $1,0}' "$t/cover" >"$t/graph"
PRIOR_GRAPH="$t/graph" "$w/repair" "$t/private.db" "$k" white 0 1 16 1 "$t/solved"
test ! -s "$t/solved/gaps"
cat "$t/"{3,4,5,1,2}.tsv "$t/solved/win.tsv" >"$t/combined"
for ((j=8;j<=30;j++));do cat "$t/$j.tsv" >>"$t/combined";done
for j in 31 32;do
  awk -F'\t' '{print substr($1,1,57)"\t{\"outcome\":\"win\",\"children\":[{\"move\":\""substr($1,58)"\",\"proof\":"$2"}]}"}' "$t/$j.tsv" >>"$t/combined"
done
zstd -qdc "$d/proofs.zst" |cmp - "$t/combined"
bash "$d/replay.sh" "$w"
