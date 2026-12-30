#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$(realpath "${1:?week tools}")
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
p=$(cat "$d/../qa4-c6/root")c8g4
v=${p}b2b3g4e2g1e2d5b3a2b3
for f in origins knight refutations;do zstd -qdc "$d/$f.zst" >"$t/$f";done
for first in a4c6b7c6c4d5d8d5 c4d5d8d5a4c6b7c6;do
  base=xc2c4b8c6d1a4d7d5${first}g2g4c8g4
  for captures in g4e2g1e2d5b3a2b3 d5b3a2b3g4e2g1e2;do
    dst=${base}b2b3${captures}
    sed "s/^$v/$dst/" "$t/origins" >"$t/$dst.source"
    cat "$t/$dst.source" >>"$t/all"
    sed "s/^$v/$dst/" "$d/remaining" >>"$t/left"
    echo "$dst" >>"$t/roots"
  done
  for captures in g4e2f1e2d5d2b1d2 d5d2b1d2g4e2f1e2;do
    sed "s/^${p}a2a3g4e2f1e2d5d2b1d2/${base}a2a3${captures}/" "$t/knight" >>"$t/all"
  done
  sed "s/^$p/$base/" "$t/refutations" >>"$t/all"
done
"$w/check" <"$t/all" >"$t/signs"
"$w/bits" <"$t/all"|cmp - "$t/signs"
cmp "$t/signs" "$d/signs.tsv"
awk 'seen[$1]++{exit 1} END{if(NR!=194)exit 1}' "$t/signs"
"$w/check" --positions <"$t/roots"|cut -f2-|sort -u >"$t/fens"
test "$(wc -l <"$t/fens")" = 1
"$w/book" "$t/verified" add <"$t/all"
while read -r k;do
  grep "^$k" "$t/left" >"$t/expected"
  test "$(wc -l <"$t/expected")" = 13
  awk '{print $1,0}' "$t/expected" "$t/$k.source" >"$t/graph"
  PRIOR_GRAPH="$t/graph" "$w/repair" "$t/verified" "$k" black 0 1 16 1 "$t/$k"
  test ! -s "$t/$k/win.tsv"
  sort "$t/$k/gaps"|cmp - "$t/expected"
done <"$t/roots"
echo 'All four histories reproduced the same 13 open continuations.'
