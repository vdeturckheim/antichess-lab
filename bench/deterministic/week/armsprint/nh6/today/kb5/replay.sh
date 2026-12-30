#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
test "$#" = 3
w=$(realpath "$1")
v=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$3"
cd "$3"
k=$(cat "$d/prefix")
echo "$k" | "$w/check" --positions | "$w/expand" | cut -f1 | sort >legal
test "$(wc -l <legal)" -eq 20
cut -f1 "$d/sign" | sort -u >known
test "$(wc -l <known)" -eq 19
printf '%s\n' "${k}h6f8" | cat - known | sort | cmp - legal
zstd -qdc "$d/moves.zst" >moves
exec 3<moves
i=0
while read -r key sign tree states n depth;do
  i=$((i+1))
  test "$sign" = 1
  head -n "$n" <&3 >"$i.dag"
  printf '%s\t1\n' "$key" >>manifest
done <"$d/sign"
test "$(wc -c <&3)" = 0
"$v/verify" . <manifest >array
"$v/verifybits" . <manifest >bitboard
cmp array bitboard
cmp array "$d/sign"
echo "19/20 White wins, unresolved after ${k}h6f8"
echo "${k}h6f8" | "$w/check" --positions | "$w/expand" | cut -f1 | sort >choices
test "$(wc -l <choices)" -eq 18
zstd -qdc "$d/refutations.zst" >trees
"$w/check" <trees >proofs
"$w/bits" <trees | cmp - proofs
awk '$2!=1{exit 1}{print $1}' proofs | sort -u >lost
test "$(wc -l <lost)" -eq 9
comm -23 choices lost >remaining
test "$(wc -l <remaining)" -eq 9
echo "9 of 18 White moves after ...Bf8 are proven losses. See remaining."
