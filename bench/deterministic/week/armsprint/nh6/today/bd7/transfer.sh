#!/usr/bin/env bash
# Recheck new histories offline. No reliance on a board hash or a clock reset.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
p=xc2c4b7b5c4b5d7d6a2a4b8c6b5c6g8h6g2g4h6g4d1c2g4f2c2h7h8h7e1f2h7h2h1h2c8d7c6d7e8d7
swap(){
    local name=$1 a=$p$2 b=$p$3
    printf '%s\n' "$a" "$b"|"$w/check" --positions >"$name.positions"
    [[ $(wc -l <"$name.positions") == 2 && $(cut -f2 "$name.positions"|cut -d' ' -f1-4 |sort -u|wc -l) == 1 ]]
    awk -v a="$a" -v b="$b" 'index($1,a)==1{sub(a,b);print}' trees >"$name.tsv"
    "$w/check" <"$name.tsv" >"$name.signed"
    "$w/bits" <"$name.tsv" |cmp - "$name.signed"
    awk -v a="$a" -v b="$b" 'index($1,a)==1{sub(a,b);print}' "$d/trees.sign" |cmp - "$name.signed"
    [[ -s "$name.signed" ]]
}
zstd -dc "$d/trees.zst" >trees
swap rook a1a3d7c6h2h6g7h6 h2h6g7h6a1a3d7c6
swap knights h2h6g7h6g1f3d7c6b1a3 h2h6g7h6b1a3d7c6g1f3
cat rook.signed knights.signed |sort >signed
cut -f1 signed |sort -cu
comm -12 <(cut -f1 "$d/trees.sign" "$d"/*/sign |sort) <(cut -f1 signed) >duplicates
[[ ! -s duplicates ]]
wc -l rook.signed knights.signed signed
