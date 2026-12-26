#!/usr/bin/env bash
set -euo pipefail
r=bench/fourpaths
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tar -C "$tmp" -xzf "$r/trees.tar.gz"
awk -F'\t' 'NR==FNR{p[$1]=$2;next}
 FNR>1{split($0,a,",");if(a[4]=="win"){if(!(a[3] in p))exit 1
 print a[1]"/"a[2]".json\t"p[a[3]]"\twin,"a[5]}}' "$r/input.tsv" "$r/trials.csv" >"$tmp/jobs"
while IFS=$'\t' read -r file fen expected;do
  test "$(build/replay "$fen" "$tmp/$file")" = "$expected"
done <"$tmp/jobs"
wc -l <"$tmp/jobs"
