#!/usr/bin/env bash
# Regenerate the certificate and check both complete opening histories.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
v=$(realpath "$1")
mkdir -- "$2"
cd "$2"
mkdir streams
g++ -O3 -std=c++23 -I"$week/../../.." "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
k=$(head -1 "$d/../rxb1/roots")e7f6
zstd -dcq "$d/win.zst" |./ranks decode white "$k" >streams/1.dag
[[ $(head -1 streams/1.dag) == e2e4 ]]
awk '{print $1 "e7f6\t1"}' "$d/../rxb1/roots" >both
head -1 both >manifest
ln streams/1.dag streams/2.dag
"$v/verify" streams <both >array &
pid=$!
"${WHITE_BITS:-$v/verifybits}" streams <both >bits
wait "$pid"
cmp array bits
cmp array "$d/sign"
cut -f1 both|cmp - <(cut -f1 array)
awk 'NF!=6||$2!=1||seen[$1]++{exit 1}END{if(NR!=2)exit 1}' array
cut -f2- array
