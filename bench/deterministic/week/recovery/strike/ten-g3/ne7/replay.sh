#!/usr/bin/env bash
# Two independent full-history checks and a count of the other live replies.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$p/../../../..")
root=$(realpath "$week/../../..")
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3"
cd "$3"
bash "$week/bridge/replay-runs.sh" "$w" "$p/runs" 305 102 gpu
bash "$p/../replay.sh" "$w" >earlier
g3=$(<"$p/../root")
bh3=${g3}g5d2e1d2d7c6a1a2c6b6f1h3
printf '%s\t1\n' "${bh3}b6b5" |cmp - "$p/manifest"
zstd -qdc "$p/1.zst" >1.dag
for v in verify verifybits; do
    "$white/$v" . <"$p/manifest" >"$v.sign"
    cmp "$p/sign.tsv" "$v.sign"
done
cat verify.sign
"${CXX:-g++}" -std=c++23 -O3 -I"$white" -I"$root" -I"$root/bench/hard-search" \
    "$p/../follow/trace.cpp" -o trace
./trace "${bh3}b6b5" 1.dag <"$p/lines.uci"
echo "$bh3" |"$w/check" --positions |"$w/expand" |cut -f1 |sort -u >legal
cat "$p/../"{sign.tsv,siblings.sign,extension.sign} verify.sign |
    awk '$2==1{print $1}' |sort -u >verified
[[ $(wc -l <legal) == 22 ]]
comm -23 legal verified >open
echo "${bh3}e6e5" |cmp - open
echo "White wins against 21 of 22 replies. Only 13...e5 is outside this set."
