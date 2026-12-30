#!/usr/bin/env bash
# Check all published lines at the original clocks and histories.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: bash replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/armsprint/census/tree.cpp" -o trees
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
zstd -qdc "$d/refute.zst" |./trees decode >refute
"$w/check" <refute >refute.sign
"$w/bits" <refute |cmp - refute.sign
cmp "$d/refute.sign" refute.sign
old=$(grep 'h7h5g5f7e8f7h2h3' "$d/../pending")
echo "$old" | "$w/edges" >rows
cut -f2 edges.tsv |sort -u >all
cut -f1 refute.sign |sort -u >won
[[ $(wc -l <all) == 19 && $(wc -l <won) == 13 ]]
comm -13 all won >unknown
[[ ! -s unknown ]]
comm -23 all won | cmp - "$d/old-open"
for f in defense support;do
    zstd -qdc "$d/$f.zst" |./trees decode >"$f"
    "$w/check" <"$f" >"$f.sign"
    "$w/bits" <"$f" |cmp - "$f.sign"
    cmp "$d/$f.sign" "$f.sign"
done
[[ $(wc -l <defense.sign) == 12 ]]
awk '$2!=1||seen[$1]++{exit 1}' defense.sign
r=$(cat "$d/../root")
[[ $r == xc2c4b7b5c4b5d7d6b5b6c7b6g2g4c8g4f2f3g4f3g1f3g7g5f3g5 ]]
h=$r"h7h5g5f7e8f7h2h3"
b=$r"h7h5g5f7e8f7b2b4"
n=$h"g8h6h1g1f8g7g1g7f7g7d2d3d8c7c1h6g7h6d1c2c7c2b1a3c2e2e1e2"
echo "$n" | "$w/edges" >n.legal
cut -f2 edges.tsv |sort -u >n.all
[[ $(wc -l <n.all) == 20 ]]
comm -13 n.all <(cut -f1 defense.sign|sort) >n.extra
[[ ! -s n.extra ]]
mkdir graphs
i=0
while read -r k value tail;do
    [[ $value == 1 ]]
    i=$((i+1))
    printf '%s\t1\n' "$k" >>manifest
    zstd -qdc "$d/$i.zst" |./ranks decode black "$k" >"graphs/$i.dag"
done <"$d/graphs.sign"
for c in verify-dag verify-dag-bits;do
    "$w/$c" graphs <manifest |cmp - "$d/graphs.sign"
done
mkdir previous
sed -n '3p' "$d/../graphs.sign" >previous.sign
cut -f1,2 previous.sign >previous.input
zstd -qdc "$d/../3.zst" |./ranks decode black "$(cut -f1 previous.sign)" >previous/1.dag
for c in verify-dag verify-dag-bits;do
    "$w/$c" previous <previous.input |cmp - previous.sign
done
[[ $i == 4 ]]
head -3 manifest >trial.input
JOIN_SELECT=1 "$w/join" "$h" "$d/remaining" support trial trial.input graphs previous.input previous >trial.gaps
[[ ! -e trial/1.dag ]]
cut -f1 trial.gaps |sort |cmp - "$d/remaining"
[[ "$(tail -1 manifest|cut -f1)" == "$b" ]]
echo 'PASS both independent replays, Black win after 9.b4 and exact remaining gaps after 9.h3'
