#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?supply week binaries}")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
root=xc2c4b8c6d1a4d7d5a4c6b7c6c4d5d8d5g2g4c8g4e1d1
ten=${root}g4e2g1e2d5a2a1a2a8c8a2a7c8a8a7c7
gap=${ten}f7f5c7e7e8e7b1a3a8a3b2a3c6c5e2d4c5d4f1g2
test "$(cat "$d/root")" = "$root"
test "$(cat "$d/gap")" = "$gap"
zstd -qdc "$d/../qa4-c6/proofs.zst" | awk -v p="${root}g4e2" '
    index($1,p)==1 && length($1)<=77 {print}
' >"$t/base"
test "$(wc -l <"$t/base")" = 3
zstd -qdc "$d/proofs.zst" >"$t/new"
cat "$t/base" "$t/new" >"$t/all"
for tool in check bits;do
    "$w/$tool" <"$t/all" >"$t/$tool"
    tail -n +4 "$t/$tool" | cmp - "$d/signs.tsv"
done
cmp "$t/check" "$t/bits"
awk -v root="$root" -v prefix="${ten}f7f5" '
    index($1,root)!=1 || $2!=1 || seen[$1]++ || (NR>3 && index($1,prefix)!=1) {exit 1}
    END {if(NR!=57)exit 1}
' "$t/check"
"$w/book" "$t/book.db" add <"$t/all"
awk '{print $1,0}' "$t/check" "$d/gap" >"$t/plan"
PRIOR_GRAPH="$t/plan" "$w/repair" "$t/book.db" "$root" black 0 1 16 1 "$t/test"
test ! -s "$t/test/win.tsv"
cmp "$t/test/gaps" "$d/gap"
echo 'Checked 54 new Black wins and three reused wins. This plan for 6.Kd1 still requires 15.Bg2.'
zstd -qdc "$d/f4.zst" >"$t/f4"
for tool in check bits;do
    "$w/$tool" <"$t/f4" >"$t/f4.$tool"
    cmp "$t/f4.$tool" "$d/f4.tsv"
done
awk -v prefix="${gap}f5f4" '
    index($1,prefix)!=1 || $2!=1 || seen[$1]++ {exit 1}
    END {if(NR!=218)exit 1}
' "$t/f4.check"
test "$(wc -l <"$d/f4.open")" = 5
"$w/book" "$t/book.db" add <"$t/f4"
awk '{print $1,0}' "$t/check" "$t/f4.check" "$d/f4.open" >"$t/plan2"
PRIOR_GRAPH="$t/plan2" "$w/repair" "$t/book.db" "$root" black 0 1 16 1 "$t/deep"
test ! -s "$t/deep/win.tsv"
sort "$t/deep/gaps" | cmp - <(sort "$d/f4.open")
echo 'Checked 218 further Black wins. Trying 15...f4 leaves five unresolved histories at move 18.'
