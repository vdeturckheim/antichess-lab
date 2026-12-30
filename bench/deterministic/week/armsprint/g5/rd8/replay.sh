#!/usr/bin/env bash
# Verify the compact parent directly without tables or the component proofs.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
v=$(realpath "$1")
mkdir -- "$2"
cd "$2"
g++ -std=c++23 -O3 -I"$week/../../.." "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
mkdir -p join/out
k=$(head -1 "$d/sign"|cut -f1)
[[ $k == *f2e3d6d2e3d2c8d8 && ${#k} == 121 ]]
other=${k/f2e3d6d2e3d2/f2e1d6d2e1d2}
printf '%s\t1\n' "$k" "$other" >keys
zstd -dcq "$d/strategy.zst" |./ranks decode white "$k" >join/out/1.dag
sha256sum -c "$d/sha256"
[[ $(head -1 join/out/1.dag) == d2d1 ]]
ln join/out/1.dag join/out/2.dag
"$v/verify" join/out <keys >array &
pid=$!
"${WHITE_BITS:-$v/verifybits}" join/out <keys >bits
wait "$pid"
cmp array bits
cmp array "$d/sign"
cut -f1 array |cmp - <(cut -f1 keys)
awk 'NF!=6||$2!=1{exit 1}END{if(NR!=2)exit 1}' array
cut -f2- array
