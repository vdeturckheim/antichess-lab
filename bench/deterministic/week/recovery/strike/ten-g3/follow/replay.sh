#!/usr/bin/env bash
# Recheck the stored strategy from the opening, with no tablebase.
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
white=${1:?path to built White DAG verifiers}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
n=0
while IFS=$'\t' read -r key yes; do
    test "$yes" = 1
    n=$((n+1))
    zstd -dc "$d/$n.zst" >"$tmp/$n.dag"
done <"$d/manifest"
for program in verify verifybits; do
    "$white/$program" "$tmp" <"$d/manifest" >"$tmp/$program"
    cmp "$d/sign.tsv" "$tmp/$program"
done
cat "$tmp/verify"
root=$(realpath "$d/../../../../../../..")
"${CXX:-g++}" -std=c++23 -O3 -I"$white" -I"$root" -I"$root/bench/hard-search" "$d/trace.cpp" -o "$tmp/trace"
"$tmp/trace" "$(cut -f1 "$d/manifest")" "$tmp/1.dag" <"$d/lines.uci"
