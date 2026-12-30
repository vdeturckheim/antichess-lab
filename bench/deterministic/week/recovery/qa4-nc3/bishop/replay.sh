#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?week binaries}")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
cd "$t"
key=xc2c4b8c6d1a4d7d5a4c6b7c6c4d5d8d5g2g4c8g4b1c3d5a2a1a2g4e2e1e2a8d8a2a7d8d2a7c7d2b2c1b2
echo "$key"|"$w/check" --positions |"$w/expand"|cut -f1|sort >legal
test "$(wc -l <legal)" = 13
for reply in g8f6c7e7 h7h5c7e7 h7h6c7e7;do
    zstd -dcq "$d/$reply.zst" >proof
    "$w/check" <proof >sign
    "$w/bits" <proof |cmp - sign
    cmp "$d/$reply.sign" sign
    awk -v k="$key$reply" '$1!=k||$2!=-1{exit 1}END{if(NR!=1)exit 1}' sign
    if [[ ${SEARCH:-0} == 1 ]];then
        "$w/jobs/split" "$key$reply" white 17800000 14 6 3 "$reply.gap" >again
        test ! -s "$reply.gap"
        cmp proof again
    fi
    echo "$key${reply:0:4}" >>ruled
    cat sign
done
comm -23 legal ruled >left
test "$(wc -l <left)" = 10
