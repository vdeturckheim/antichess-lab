#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_TOOLS WHITE_TOOLS NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "$d/../../..")
repo=$(realpath "$src/../../..")
w=$(realpath "$1")
white=$(realpath "$2")
mkdir -- "$3"
cd "$3"
base=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2b7b5
g++ -O3 -march=native -std=c++23 -I"$repo" "$src/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
mkdir pieces
i=0
while read -r key sign rest; do
    i=$((i+1))
    [[ $key == "$base"* && $sign == 1 ]]
    printf '%s\t1\n' "$key" >>manifest
    zstd -qdc "$d/$i.zst" | ./ranks decode white "$key" >"pieces/$i.dag" 2>size
    printf '%d\t%s\n' "$i" "$(cat size)" >>components.tsv
done <"$d/signatures"
cmp components.tsv "$d/components.tsv"
for v in verify verifybits; do
    "$white/$v" pieces <manifest | cmp - "$d/signatures"
done
zstd -qdc "$d/trees.zst" >trees
"$w/check" <trees >small
"$w/bits" <trees | cmp - small
awk -v k="$base" 'index($1,k)!=1 || $2!=1 || seen[$1]++ {exit 1} END{if(!NR)exit 1}' small
# Exit 2 here means the proposed strategy has unresolved branches.
code=0
"$white/join" "$base" /dev/null trees partial manifest pieces >gaps || code=$?
[[ $code == 2 && -s gaps && ! -e partial/1.dag ]]
cmp gaps "$d/gaps"
printf 'Checked %d trees and %d graphs. %d histories remain open.\n' "$(wc -l <small)" "$i" "$(wc -l <gaps)"
