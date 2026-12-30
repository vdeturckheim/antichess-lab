#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$(realpath "${1:?week tools}")
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
k=xc2c4b8c6d1b3b7b5b3b5
a=xc2c4b8c6d1a4b7b5a4b5
zstd -qdc "$d/trees.zst" >"$t/base"
printf '%s\n' "$k" "$a" |"$w/check" --positions |cut -f2- |sort -u >"$t/pos"
test "$(wc -l <"$t/pos")" = 1
for root in "$k" "$a";do
  echo "$root" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >"$t/moves"
  test "$(wc -l <"$t/moves")" = 22
  if [[ $root == "$k" ]]; then
    cut -d' ' -f1 "$d/screen.jobs" |cmp - <(cut -d, -f1 "$d/measures.csv")
    cut -d' ' -f1 "$d/screen.jobs" |awk 'length==25' |sort -u >"$t/seen"
    grep -v "^${k}c6b4$" "$t/moves" |cmp - "$t/seen"
  fi
  printf '%s\n' "${root}g7g5b5g5c6e5g5g8e5c4" "${root}g7g5b5g5c6a5g5g8a5c4" |"$w/check" --positions |cut -f2- >"$t/nxc4"
  test "$(wc -l <"$t/nxc4")" = 2
  test "$(sort -u "$t/nxc4"|wc -l)" = 1
  sed "s/^$k/$root/" "$t/base" >"$t/$root.src"
  sed "s/^$k/$root/" "$d/open" >"$t/$root.pending"
  awk 'length($1)==25 {print $1}' "$t/$root.src" |sort >"$t/direct"
  test "$(wc -l <"$t/direct")" = 7
  test -z "$(comm -23 "$t/direct" "$t/moves")"
  cat "$t/$root.src" >>"$t/all"
done
"$w/check" <"$t/all" >"$t/signs"
"$w/bits" <"$t/all" |cmp - "$t/signs"
cmp "$d/signs.tsv" "$t/signs"
awk 'seen[$1]++ || ($2!=1 && $2!=-1) {exit 1}
  {b=(substr($1,22,4)=="g7g5"); black=(((length($1)-1)%8==4)==($2==1)); if (b!=black) exit 1}' "$t/signs"
"$w/book" "$t/verified" add <"$t/all"
for root in "$k" "$a";do
  for move in c6a5 d7d6 g7g5;do
    key=$root$move
    side=white
    if [[ $move == g7g5 ]]; then side=black; fi
    grep "^$key" "$t/$root.pending" >"$t/expected"
    grep "^$key" "$t/$root.src" >"$t/known"
    awk '{print $1,0}' "$t/known" "$t/expected" >"$t/plan"
    PRIOR_GRAPH="$t/plan" "$w/repair" "$t/verified" "$key" "$side" 0 1 16 1 "$t/$key"
    test ! -s "$t/$key/win.tsv"
    sort "$t/$key/gaps" |cmp - "$t/expected"
    cat "$t/$key/report"
  done
  grep "^${root}c6a5" "$t/$root.pending" |"$w/check" --positions |cut -f2- >"$t/twin"
  test "$(wc -l <"$t/twin")" = 2
  test "$(sort -u "$t/twin"|wc -l)" = 1
done
echo 'Seven third moves refuted and three partial frontiers reconstructed under both histories.'
