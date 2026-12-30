#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
v=$(realpath -e "$1")
mkdir -- "$2"
cd "$2"
mkdir streams
zstd -qdc "$d/e6.zst" >streams/1.dag
zstd -qdc "$d/f8.zst" >streams/3.dag
ln streams/1.dag streams/2.dag
ln streams/3.dag streams/4.dag
awk '$2!=1||seen[$1]++{exit 1} {print $1 "\t1"}END{if(NR!=4)exit 1}' "$d/white.sign" >manifest
"$v/verify" streams <manifest >verified
"${WHITE_BITS:-$v/verifybits}" streams <manifest |cmp - verified
cmp verified "$d/white.sign"
echo 'Both engines verified four White wins.'
