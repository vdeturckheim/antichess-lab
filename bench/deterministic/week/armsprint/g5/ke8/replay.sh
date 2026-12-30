#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# = 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIRECTORY' >&2;exit 2; }
w=$(realpath "$1")
v=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
repo=$(realpath "$week/../../..")
mkdir "$3"
cd "$3"
key=$(cat "$d/key")
other=${key/f2e3d6d2e3d2/f2e1d6d2e1d2}
[[ "$key" != "$other" && "$key" == *a1b1e7e8 ]]
printf '%s\n' "$key" "$other"| "$w/check" --positions >positions
test "$(cut -f2- positions|sort -u|wc -l)" -eq 1
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
mkdir streams
zstd -qdc "$d/ke8.zst" | ./ranks decode white "$key" >streams/1.dag
test "$(head -1 streams/1.dag)" = b1d1
for suffix in '' .2;do
  k=$key
  if [[ -n "$suffix" ]];then k=$other;fi
  printf '%s\t1\n' "$k" >"manifest$suffix"
  "$v/verify" streams <"manifest$suffix" >"array$suffix"
  "$v/verifybits" streams <"manifest$suffix" >"bits$suffix"
  cmp "array$suffix" "bits$suffix"
  sed "s/^$key/$k/" "$d/sign" |cmp - "array$suffix"
done
cat array array.2
