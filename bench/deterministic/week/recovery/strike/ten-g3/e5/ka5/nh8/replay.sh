#!/usr/bin/env bash
# Replay the one White stream under three full prefixes.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "$1")
mkdir "$2"
cd "$2"
start=$(cat "$p/../root")
standard=${start}g3g4a5b4c3b4h8d8
swap=${start%????????????}g8e7d2c3b6a5g3g4a5b4c3b4h8d8
third=${start%????}a5b4c3b4g8e7g3g4h8d8
zstd -qdc "$p/strategy.zst" >1.dag
k=${standard}g4g5e7g6e3e4d8d2c1d2g6h8
awk -v k="$k" '$1!=k||$2!=1||$4!=3098633||$5!=1931910||$6!=172{exit 1}END{if(NR!=1)exit 1}' "$p/sign"
for prefix in "$standard" "$swap" "$third";do
    sed "s/^$standard/$prefix/" "$p/sign" >expected
    cut -f1,2 expected >manifest
    for tool in verify verifybits;do
        "$white/$tool" . <manifest |cmp - expected
    done
    cat expected
done
