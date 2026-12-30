#!/usr/bin/env bash
# Recover six White strategies, then replay each under two legal histories.
set -euo pipefail
export LC_ALL=C
test "$#" -eq 3 || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2; exit 2; }
w=$(realpath "$1")
v=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
repo=$(realpath "$week/../../..")
mkdir "$3"
cd "$3"
mkdir streams
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
mapfile -t keys <"$d/roots"
test "${#keys[@]}" -eq 2
first=${keys[0]}
second=${keys[1]}
[[ "$first" != "$second" && "$second" = "${first/f2e3d6d2e3d2/f2e1d6d2e1d2}" ]]
"$w/check" --positions <"$d/roots" >positions
test "$(cut -f2- positions|sort -u|wc -l)" -eq 1
i=0
while read -r key outcome rest; do
  move=${key#"$first"}
  [[ "${#move}" -eq 4 && "$outcome" == 1 ]]
  i=$((i+1))
  zstd -qdc "$d/$move.zst" | ./ranks decode white "$key" >"streams/$i.dag"
  printf '%s\t1\n' "$first$move" >>manifest
  printf '%s\t1\n' "$second$move" >>manifest.2
done <"$d/sign"
test "$i" -eq 6
for suffix in '' .2; do
  k=$first
  if [[ -n "$suffix" ]]; then k=$second; fi
  echo "$k" | "$w/check" --positions | "$w/expand" | cut -f1 | sort -u >"legal$suffix"
  test "$(wc -l <"legal$suffix")" -eq 11
  cut -f1 "manifest$suffix" | sort -u >"covered$suffix"
  comm -23 "legal$suffix" "covered$suffix" >"remaining$suffix"
  test "$(wc -l <"remaining$suffix")" -eq 5
  "$v/verify" streams <"manifest$suffix" >"array$suffix"
  "$v/verifybits" streams <"manifest$suffix" >"bitboard$suffix"
  cmp "array$suffix" "bitboard$suffix"
  sed "s/^$first/$k/" "$d/sign" | cmp - "array$suffix"
done
cut -c150- remaining | cmp - "$d/open"
cut -c150- remaining.2 | cmp - "$d/open"
echo 'Six White wins from each history. Five uncovered replies per history.'
