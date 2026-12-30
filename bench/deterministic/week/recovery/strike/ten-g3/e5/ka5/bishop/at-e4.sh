#!/usr/bin/env bash
# Replay the 22 earlier replies to 20.e4 and derive both missing keys.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3";cd "$3"
root=$(cat "$d/../root")g3g4a5b4c3b4h8d8g4g5e7g6
key=${root}e3e4
echo "$key"|"$w/check" --positions|"$w/expand"|cut -f1|sort >legal
[[ $(wc -l <legal) == 24 ]]
zstd -qdc "$d/../counters.zst" |awk -v k="$key" 'index($1,k)==1 && length($1)==length(k)+4' >earlier
"$w/check" <earlier >trees
"$w/bits" <earlier|cmp - trees
awk 'NF!=3||$2!=1{exit 1} {print $1}END{if(NR!=21)exit 1}' trees >covered
bash "$d/replay.sh" "$white" rook >rook.sign
cut -f1 rook.sign >>covered
sort covered >initial
comm -23 legal initial >remaining
printf '%s\n' "$key"{h7h5,h7h6} |cmp - remaining
comm -13 legal initial |cmp - /dev/null
echo '22 of 24 covered in this batch'
cat remaining
