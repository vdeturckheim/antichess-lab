#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
v=$(realpath -e "$1")
mkdir -- "$2"
cd "$2"
mkdir streams
zstd -qdc "$d/kf8.zst" >streams/1.dag
ln streams/1.dag streams/2.dag
awk '$2!=1||seen[$1]++{exit 1} {print $1 "\t1"}END{if(NR!=2)exit 1}' "$d/white.sign" >manifest
"$v/verify" streams <manifest >verified
"${WHITE_BITS:-$v/verifybits}" streams <manifest |cmp - verified
cmp verified "$d/white.sign"
echo 'Both engines verified two White histories.'
