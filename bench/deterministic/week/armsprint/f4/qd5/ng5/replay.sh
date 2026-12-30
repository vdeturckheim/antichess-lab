#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIRECTORY' >&2;exit 2; }
w=$(realpath "$1")
v=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../..")
repo=$(realpath "$week/../../..")
mkdir "$3"
cd "$3"
g++ -O3 -std=c++23 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
zstd -qdc "$d/trees.zst" >trees
"$w/check" <trees >tsign
"$w/bits" <trees |cmp - tsign
cmp "$d/tsign" tsign
base=$(cat "$d/../key")g8h6d5f7e8f7h2h3c8h3g1h3
printf '%s\n' "${base}f7f6" "${base}f7g6" >roots
awk '{print $1 "\t1\t0"}' roots >manifest
"$w/check" --positions <roots |"$w/expand"|cut -f1|sort >legal
awk '$2!=1{exit 1}{print $1}' tsign >claimed
sed 's/$/h3g5/' roots >>claimed
sort claimed|cmp - legal
mkdir streams
zstd -qdc "$d/choices.zst" | ./ranks decode white "${base}f7f6" >streams/1.dag
test "$(head -1 streams/1.dag)" = h3g5
ln streams/{1,2}.dag
"$v/verify" streams <manifest >sign &
check=$!
"$v/verifybits" streams <manifest >bits
wait "$check"
cmp sign bits
cmp sign "$d/sign"
echo 'Each king move allows only 16.Ng5 to win for White'
