#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$(realpath "${1:?week tools}")
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
k=xc2c4b8c6d1b3b7b5b3b5c6a5
a=xc2c4b8c6d1a4b7b5a4b5c6a5
base=b5d7a5c4d7d8e8d8g2g4c8g4b2b3
n=${k}${base}g4e2g1e2c4d2b1d2
for s in white black;do zstd -dcq "$d/$s.zst" >"$t/$s";done
cut -c1-73 "$d/open" |sort -u >"$t/pending"
test "$(wc -l <"$t/pending")" = 12
"$w/check" --positions <"$t/pending" |"$w/expand" |cut -f1 |sort >"$t/choices"
test "$(wc -l <"$t/choices")" = 276
awk 'length($1)==77 && $3==588000{print $1}' "$d/screen.jobs" |sort |cmp - "$t/choices"
cut -f1 "$t/black" |sort >"$t/bad"
test "$(wc -l <"$t/bad")" = 97
test -z "$(comm -23 "$t/bad" "$t/choices")"
"$w/check" --positions <"$d/open" |cut -f2- |sort -u >"$t/fen"
test "$(wc -l <"$t/fen")" = 57
zstd -dcq "$d/../trees.zst" |grep "^$k" >"$t/above"
test "$(wc -l <"$t/above")" = 7
for p in "$a" "$k";do
  sed "s/^$k/$p/" "$t/above" >"$t/$p.src"
  for order in g4e2g1e2c4d2b1d2 c4d2b1d2g4e2g1e2;do
    root=$p$base$order
    echo "$root" >>"$t/roots"
    sed "s/^$n/$root/" "$t/white" >>"$t/$p.src"
    sed "s/^$n/$root/" "$t/black" >>"$t/counter"
    sed "s/^$n/$root/" "$d/open" >>"$t/$p.open"
  done
  cat "$t/$p.src" >>"$t/all"
done
"$w/check" --positions <"$t/roots" |cut -f2- |sort -u >"$t/board"
test "$(wc -l <"$t/board")" = 1
for f in all counter; do
  "$w/check" <"$t/$f" >"$t/$f.sign"
  "$w/bits" <"$t/$f" |cmp - "$t/$f.sign"
  awk -v f="$f" 'seen[$1]++ || ($2!=1 && $2!=-1) {exit 1}
    {white=((length($1)-1)%8==0)==($2==1);if(white!=(f=="all"))exit 1}' "$t/$f.sign"
done
cat "$t/all.sign" "$t/counter.sign" |cmp - "$d/signs.tsv"
"$w/book" "$t/verified" add <"$t/all"
for p in "$a" "$k";do
  awk '{print $1,0}' "$t/$p.src" "$t/$p.open" >"$t/plan"
  PRIOR_GRAPH="$t/plan" "$w/repair" "$t/verified" "$p" white 0 1 16 1 "$t/$p"
  test ! -s "$t/$p/win.tsv"
  sort "$t/$p/gaps" |cmp - <(sort "$t/$p.open")
  cat "$t/$p/report"
done
echo 'Both opening histories reproduced. The Na5 line is still open.'
