#!/usr/bin/env bash
# Rebuild exact move lists from 7.Nxg5 and verify all archived strategies.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: bash replay.sh WEEK_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/armsprint/census/tree.cpp" -o trees
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
zstd -qdc "$d/quick.zst" | ./trees decode >quick
zstd -qdc "$d/tactics.zst" >tactics
for f in quick tactics; do
    "$w/check" <"$f" >"$f.sign"
    "$w/bits" <"$f" |cmp - "$f.sign"
    cmp "$d/$f.sign" "$f.sign"
done
mkdir graphs
i=0
while read -r k sign rest;do
    [[ $sign == 1 ]]
    i=$((i+1))
    printf '%s\t1\n' "$k" >>manifest
    zstd -qdc "$d/$i.zst" | ./ranks decode black "$k" >"graphs/$i.dag"
done <"$d/graphs.sign"
for c in verify-dag verify-dag-bits; do
    "$w/$c" graphs <manifest |cmp - "$d/graphs.sign"
done
r=$(cat "$d/root")
[[ $r == xc2c4b7b5c4b5d7d6b5b6c7b6g2g4c8g4f2f3g4f3g1f3g7g5f3g5 ]]
printf '%s\n' "$r" "${r}h7h5g5f7" "${r}h7h6g5f7" | "$w/edges" >legal
for h in h7h5 h7h6;do
    a=$r$h
    b=${a}g5f7
    c=${b}e8f7
    [[ $(awk -v a="$a" '$2==a{print $3}' edges.tsv) == "$b" ]]
    [[ $(awk -v b="$b" '$1==b{print $2}' edges.tsv|sort -u) == "$c" ]]
    awk -v c="$c" '$2==c{print $3}' edges.tsv |sort -u >"$h.legal"
    [[ $(wc -l <"$h.legal") == 19 ]]
done
cat h7h{5,6}.legal |sort >choices
{ cat quick.sign;awk 'length($1)==69' "$d/graphs.sign"; } |awk '$2!=1 || seen[$1]++{exit 1}{print $1}' |sort >won
comm -13 choices won >extra
[[ ! -s extra ]]
comm -23 choices won |cmp - "$d/open"
awk '{print substr($1,54,4),substr($1,66,4),"Black wins"}' won
zstd -qdc "$d/partial.zst" | ./trees decode >partial
"$w/check" <partial >partial.sign
"$w/bits" <partial |cmp - partial.sign
awk '$2!=1{exit 1}{n+=$3}END{if(NR!=439||n!=389220)exit 1}' partial.sign
for move in b2b4 h2h3;do
   u=${r}h7h5g5f7e8f7${move}
   JOIN_SELECT=1 "$w/join" "$u" "$d/reach" partial "$move" manifest graphs >"$move.gaps"
   [[ ! -e $move/1.dag ]]
done
cat b2b4.gaps h2h3.gaps |cut -f1 |sort -u >pending
sort "$d/pending" |cmp - pending
echo 'PASS both tree and graph verifiers'
