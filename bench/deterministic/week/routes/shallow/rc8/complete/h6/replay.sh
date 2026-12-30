#!/usr/bin/env bash
# Replay the complete archived strategy, with no heuristic or tablebase.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_BIN NEW_DIR' >&2;exit 2; }
v=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../../..")
mkdir -- "$2"
cd "$2"
g++ -std=c++23 -O3 -march=native -I"$week/../../.." "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
mkdir out
p=xc2c4b7b5c4b5d7d6d1a4
k=${p}b8a6a4a6c8a6b5a6d8b8b2b3b8b3a2b3h7h6
alt=${p}c8a6a4a6b8a6b5a6d8b8b2b3b8b3a2b3h7h6
printf '%s\t1\n' "$k" "$alt" >keys
cmp keys "$d/dual"
zstd -qdc "$d/strategy.zst"|./ranks decode white "$k" >out/1.dag 2>sizes
cmp sizes "$d/sizes"
sha256sum -c "$d/sha256"
[[ $(head -1 out/1.dag) == g1f3 ]]
ln out/1.dag out/2.dag
"$v/verify" out <keys >array &
pid=$!
"$v/verifybits" out <keys >bits
wait "$pid"
cmp array bits
cmp array "$d/array"
cut -f1 keys |cmp - <(cut -f1 array)
awk 'NF!=6 || $2!=1 {exit 1} END{if(NR!=2)exit 1}' array
cut -f2- array
