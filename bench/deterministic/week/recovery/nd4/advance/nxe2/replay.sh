#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?path to week tools}")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
q=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5c6d4b5d7d4e2
test "$(cat "$d/root")" = "$q"
zstd -qdc "$d/proofs.zst" > "$t/trees"
"$w/check" <"$t/trees" >"$t/check"
"$w/bits" <"$t/trees" >"$t/bits"
cmp "$t/check" "$d/signs.tsv"
cmp "$t/bits" "$d/signs.tsv"
awk -v q="$q" '
    index($1,q)!=1 || $2!=1 || seen[$1]++ {exit 1}
    {n[length($1)]++}
    END{if(NR!=31 || n[49]!=6 || n[53]!=14 || n[57]!=11)exit 1}
' "$t/check"
{
    for a in d7d8 d7c7 d7e8;do echo "${q}${a}e2c1";done
    for a in e1e2 f1e2 g1e2;do echo "${q}${a}c8d7";done
} |sort |cmp - <(awk 'length($1)==49{print $1}' "$t/check"|sort)
echo 'Both checkers accepted 6 White wins on move 7, 14 Black wins on move 7 and 11 White wins on move 8.'
