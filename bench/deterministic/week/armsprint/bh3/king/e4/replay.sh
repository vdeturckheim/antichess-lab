#!/usr/bin/env bash
# The other rook line is only a source of hints during search.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../..")
v=$(realpath "$1")
mkdir -- "$2"
cd "$2"
g++ -O3 -std=c++23 -I"$week/../../.." "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
k=$(head -1 "$d/../../residual" |cut -c1-109)e8d7c6d7e7e5d7c8be5e4
grep -Fxq "$k" "$d/../open17"
mkdir solved
zstd -dcq "$d/e4.zst" |./ranks decode white "$k" >solved/1.dag
[[ $(head -1 solved/1.dag) == c8e6 ]]
printf '%s\t1\n' "$k" >manifest
"$v/verify" solved <manifest >signed
"$v/verifybits" solved <manifest |cmp - signed
cmp signed "$d/signed"
awk -v k="$k" '$1!=k || $2!=1 || NF!=6{exit 1}END{if(NR!=1)exit 1}' signed
cut -f2- signed
