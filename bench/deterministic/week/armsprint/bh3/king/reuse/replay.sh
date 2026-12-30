#!/usr/bin/env bash
# Rebuild each full stream without search or tables.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../..")
v=$(realpath "$1")
mkdir -- "$2"
cd "$2"
g++ -O3 -std=c++23 -I"$week/../../.." "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
k=$(head -1 "$d/../../residual" |cut -c1-109)e8d7c6d7a7a6d7c8n
printf '%s\t1\n' "$k" >manifest
mkdir base1 warm1
zstd -qdc "$d/../wins/a7a6d7c8n.zst" |./ranks decode white "$k" >base1/1.dag
zstd -qdc --patch-from=base1/1.dag "$d/warm.patch.zst" >warm1/1.dag
sha256sum -c "$d/streams.sha256"
for arm in base1 warm1;do
    "$v/verify" "$arm" <manifest >"$arm.sign"
    "$v/verifybits" "$arm" <manifest |cmp - "$arm.sign"
    cmp "$arm.sign" "$d/$arm.sign"
    awk -v k="$k" '$1!=k || $2!=-1 || NF!=6{exit 1}END{if(NR!=1)exit 1}' "$arm.sign"
    cut -f2- "$arm.sign"
done
