#!/usr/bin/env bash
# Offline reproduction of an incomplete White strategy. A gap is not a draw.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_BIN NEW_DIR' >&2;exit 2; }
v=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
mkdir -- "$2"
cd "$2"
for s in "$d/stitch.cpp" "$week/recovery/strike/ten-g3/pilot/ranks.cpp";do
    g++ -std=c++23 -O3 -march=native -I"$week/../../.." "$s" -o "$(basename "$s" .cpp)"
done
mkdir dag
root=xc2c4b7b5c4b5d7d6d1a4b8a6a4a6c8a6b5a6d8b8b2b3b8b3a2b3a8c8
awk -v root="$root" 'index($1,root)!=1||seen[$1]++{exit 1}
    {print $1 "\t1"} END{if(NR!=95)exit 1}' "$d/stats" >manifest
zstd -qdc "$d/streams.zst" >raw
exec 3<raw
i=0
while read -r key flag len;do
    ((++i))
    head -c "$len" <&3 | ./ranks decode white "$key" >"dag/$i.dag" 2>>sizes
done < <(paste manifest "$d/lengths")
[[ $i == 95 && $(wc -c <&3) == 0 ]]
exec 3<&-
cmp sizes "$d/sizes"
sha256sum --quiet -c "$d/digests"
if [[ ${RECHECK:-1} == 1 ]];then
    "$v/verify" dag <manifest >sign &
    pid=$!
    "$v/verifybits" dag <manifest >bits
    wait "$pid"
    cmp sign bits
    cut -f1-6 "$d/stats" |cmp - sign
fi
code=0
/usr/bin/time -f '%e %U %M %x' -o stitch.time ./stitch white "$root" manifest dag >partial 2>unresolved ||code=$?
[[ $code == 2 ]]
cmp unresolved "$d/run95/unresolved"
awk '$1=="missing"{print $2}' unresolved|sort >actual
k=${root}g1f3g7g5f3g5h7h6g5f7e8f7e2e4d6d5e4d5f7e6d5e6h8h7a1a3g8f6g2g4f6g4h2h3g4f2e1f2
printf '%s\n' "${k}c8a8" "${k}c8e8" "${k}h7f7"|cmp - actual
tail -1 unresolved
cat stitch.time
