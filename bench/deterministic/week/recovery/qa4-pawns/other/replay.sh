#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$(realpath "${1:?path to week tools}")
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
prefix=xc2c4b8c6d1a4d7d5
canonical=${prefix}a4c6b7c6c4d5d8d5g2g4c8g4b2b3g4e2
zstd -qdc "$d/trees.zst" >"$t/trees"
for piece in e1e2 f1e2; do
  root=${canonical}${piece}d5b3a2b3
  for first in a4c6b7c6c4d5d8d5 c4d5d8d5a4c6b7c6; do
    for later in g4e2${piece}d5b3a2b3 d5b3a2b3g4e2${piece}; do
      key=${prefix}${first}g2g4c8g4b2b3${later}
      echo "$key" >>"$t/roots"
      echo "$key" >>"$t/$piece"
      grep "^$root" "$t/trees" |sed "s/^$root/$key/" >"$t/$key.tsv"
      cat "$t/$key.tsv" >>"$t/all"
      grep "^$root" "$d/open" |sed "s/^$root/$key/" >"$t/$key.expected"
      if [[ $piece == f1e2 ]]; then
        for capture in e8e7 g8e7; do
          grep 'g1e2g7g5c1g5f7f5' "$t/$key.expected" |sed "s/\$/$capture/" |"$w/check" --positions |cut -f2- >"$t/positions"
          test "$(wc -l <"$t/positions")" -eq 2
          test "$(sort -u "$t/positions" |wc -l)" -eq 1
        done
      fi
    done
  done
  "$w/check" --positions <"$t/$piece" |cut -f2- |sort -u >"$t/fen"
  test "$(wc -l <"$t/fen")" -eq 1
done
"$w/check" <"$t/all" >"$t/signs"
"$w/bits" <"$t/all" |cmp - "$t/signs"
cmp "$t/signs" "$d/signs.tsv"
awk 'seen[$1]++ || ($2==1)!=((length($1)-1)%8==4) {exit 1}' "$t/signs"
"$w/book" "$t/verified" add <"$t/all"
while read -r key; do
  awk '{print $1,0}' "$t/$key.tsv" "$t/$key.expected" >"$t/plan"
  PRIOR_GRAPH="$t/plan" "$w/repair" "$t/verified" "$key" black 0 1 16 1 "$t/$key"
  test ! -s "$t/$key/win.tsv"
  sort "$t/$key/gaps" |cmp - "$t/$key.expected"
done <"$t/roots"
echo "Witnesses verified for eight histories. All eight remain open."
