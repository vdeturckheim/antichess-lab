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
awk '$2==15 && $3==16{print $1 "d8a8a2a8e8d7h3h6g7h6\t1"}' "$d/../coverage" >pair
[[ $(wc -l <pair) == 2 && $(sort -u pair|wc -l) == 2 ]]
cmp pair <(cut -f1,2 "$d/results")
k=$(head -1 pair|cut -f1)
g++ -O3 -march=native -std=c++23 -I"$repo" "$src/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
zstd -qdc "$d/win.zst" |./ranks decode white "$k" >final/1.dag 2>size
cmp size "$d/size"
[[ $(head -1 final/1.dag) == c6d7 ]]
ln final/{1,2}.dag
for v in verify verifybits;do "$white/$v" final <pair |cmp - "$d/results";done
zstd -qdc "$d/small.zst" >small
"$w/check" <small >short
"$w/bits" <small |cmp - short
cmp short "$d/short"
# Validate provenance counts separately from the complete strategy.
[[ $(wc -l <short) == 26 && $(wc -l <"$d/parts") == 25 ]]
cut -f1,2 short "$d/parts" >manifest
cut -f1 manifest |"$w/check" --positions >boards
paste manifest boards |awk -v k="${k}c6d7" '
    index($1,k)!=1 || $1!=$3 || ($5!="w" && $5!="b") || $2!=($5=="w"?1:-1) || seen[$1]++ {exit 1}
    END{if(NR!=51)exit 1}'
cat "$d/results"
