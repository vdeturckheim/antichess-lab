#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_TOOLS WHITE_TOOLS NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "$d/../../../..")
repo=$(realpath "$src/../../..")
w=$(realpath "$1")
white=$(realpath "$2")
mkdir -- "$3"
cd "$3"
mkdir final
awk '$2==15 && $3==16{print $1 "d8a8a2a8h6g8\t1"}' "$d/../coverage" >pair
[[ $(wc -l <pair) == 2 && $(sort -u pair|wc -l) == 2 ]]
cmp pair <(cut -f1,2 "$d/results")
k=$(head -1 pair|cut -f1)
g++ -O3 -march=native -std=c++23 -I"$repo" "$src/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
zstd -qdc "$d/win.zst" |./ranks decode white "$k" >final/1.dag 2>size
cmp size "$d/size"
[[ $(head -1 final/1.dag) == a8e8 ]]
ln final/{1,2}.dag
for v in verify verifybits;do "$white/$v" final <pair |cmp - "$d/results";done
zstd -qdc "$d/small.zst" >small
"$w/check" <small >short
"$w/bits" <small |cmp - short
cmp short "$d/short"
# Account for the eleven legal replies in the primary search. The final
# stream independently regenerates all of them in both histories.
awk -v k="${k}a8e8" 'index($1,k)!=1 || $2!=1 || seen[$1]++ {exit 1}END{if(NR!=11)exit 1}' short "$d/parts"
cat "$d/results"
