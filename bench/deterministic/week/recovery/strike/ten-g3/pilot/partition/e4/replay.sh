#!/usr/bin/env bash
# Count only independently replayed White wins on this full history.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIRECTORY' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
z=$(realpath "$2")
mkdir "$3";cd "$3"
k=$(cut -f1 "$d/request0")
[[ $k == *f7g6e3e4g6g7 ]]
root=${k%g6g7}
echo "$root" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
for i in {0..6};do
    key=$(cut -f1 "$d/request$i")
    printf '%s\t1\n' "$key" >>manifest
    zstd -qdc "$d/$((i+1)).zst" >"$((i+1)).dag"
done
"$z/verify" . <manifest >sign
"$z/verifybits" . <manifest |cmp - sign
cut -f1,2 sign |cmp - manifest
cmp sign "$d/result.tsv"
cut -f1 sign >won
echo "${root}g5g4" >open
test "$(wc -l <legal)" == 8
cat won open |sort |cmp - legal
echo '7/8'
cat open
touch VERIFIED
