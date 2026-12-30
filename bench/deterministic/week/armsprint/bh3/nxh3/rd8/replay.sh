#!/usr/bin/env bash
# Rebuild the two frontiers with legal moves and independently replay each game tree.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: bash replay.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
white=$(realpath "$2")
mkdir -- "$3"
cd "$3"
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/armsprint/census/tree.cpp" -o trees
zstd -qdc "$d/trees.zst" |./trees decode >trees.tsv
"$w/check" <trees.tsv >trees.sign
"$w/bits" <trees.tsv |cmp - trees.sign
cmp "$d/trees.sign" trees.sign
awk '$2!=1 || seen[$1]++{exit 1}' trees.sign
r=$(cat "$d/../../goal")a8d8
for pawn in d2d3 d2d4; do
  a=$r$pawn
  b=${a}d8b8c1h6
  c=${b}b8b2h6f8
  printf '%s\n' "$a" "$b" "$c" "${c}b2e2f8e7" "${c}b2b1f8e7"
done >parents
"$w/edges" <parents >edges.log
for pawn in d2d3 d2d4; do
  a=$r$pawn
  b=${a}d8b8c1h6
  c=${b}b8b2h6f8
  counts=$(awk -v a="$a" -v b="$b" -v c="$c" '$1==a||$1==b||$1==c {if(!s[$2]++)n[$1]++}END{print n[a],n[b],n[c]}' edges.tsv)
  [[ $counts == '14 2 3' ]]
  # The first two continuations are forced. Both captures are legal at each fork on move 17.
  printf '%s\n' "$b" "$c" "${c}b2b1a1b1" "${c}b2b1f8e7" "${c}b2e2f2e2" "${c}b2e2f8e7" |sort >expected
  awk -v a="$a" -v b="$b" -v c="$c" '$2==a"d8b8"||$2==b"b8b2"||$2==c"b2b1"||$2==c"b2e2"{print $3}' edges.tsv |sort -u |cmp - expected
  # In the bishop diversion there are only two replies on b1, three on e2.
  x=${c}b2b1f8e7
  y=${c}b2e2f8e7
  printf '%s\n' "${x}b1a1" "${x}e8e7" "${y}e2f2" "${y}e2e7" "${y}e8e7" |sort >expected
  awk -v x="$x" -v y="$y" '$1==x||$1==y{print $2}' edges.tsv |sort -u |cmp - expected
  if [[ $pawn == d2d4 ]]; then
    grep -Fxq "${x}b1a1" <(cut -f1 trees.sign)
  else
    grep -Fxq "$x" <(cut -f1 trees.sign)
  fi
  awk -v a="$a" -v b="$b" -v c="$c" '$1==a||$1==b||$1==c{if ($2!=a"d8b8" && $2!=b"b8b2") print $2}' edges.tsv |sort -u >"frontier.$pawn"
  cut -f1 trees.sign |sort -u >proved
  comm -23 "frontier.$pawn" proved >>remaining
done
cmp remaining "$d/remaining"
# Verify the win after 19.cxd7 from the unique forced capture at move 19.
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
p=${r}d2d4d8b8c1h6b8b2h6f8b2b1f8e7e8e7a1b1
k=${p}e7d7c6d7
echo "$p" |"$w/edges" >later
[[ $(cut -f2 edges.tsv |sort -u |wc -l) == 11 ]]
[[ $(awk -v p="$p" '$2==p"e7d7"{print $3}' edges.tsv) == "$k" ]]
mkdir cxd7
printf '%s\t1\n' "$k" >cxd7/manifest
zstd -qdc "$d/cxd7.zst" |./ranks decode white "$k" >cxd7/1.dag
for c in verify verifybits;do
  "$white/$c" cxd7 <cxd7/manifest |cmp - "$d/cxd7.sign"
done
awk '$2!=-1{exit 1}END{if(NR!=1)exit 1}' "$d/cxd7.sign"
echo 'PASS legal frontiers, tree and DAG checks'
