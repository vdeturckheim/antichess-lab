#!/usr/bin/env bash
# Future proof assembly. Accept one full White proof at the Qa8 gap or
# the two White proofs still needed for Ng5. Emit only a verified f6 win.
# Pass --rook to assemble 4.Rxa2 f6 instead of the 6.Rxh2 f6 history.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
offered=$(realpath "$2")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
f6=xc2c4b8c6b2b4c6b4d1c2b4a2c2h7h8h7a1a2h7h2h1h2f7f6
p=${f6}a2a7a8a7g1f3
left=${p}a7a3b1a3b7b5c4b5
right=${p}b7b5c4b5a7a3b1a3
gap=${left}c8a6b5a6d8a8
case "$(cut -f1 "$offered" |sort)" in
    "$gap" | "$(printf '%s\n' "${gap}f3g5a8g2" "${gap}f3g5f6g5")") ;;
    *) echo "expected White proof at $gap or both remaining Ng5 replies" >&2;exit 1 ;;
esac
replay(){
    "$b/check" <"$1" >"$1.signs"
    "$b/bits" <"$1" |cmp - "$1.signs"
    awk '$2!=1{exit 1}' "$1.signs"
}
replay "$offered"
# Retain White wins after Black's moves 8 through 12 only.
gzip -dc "$d/proofs.tsv.gz" |awk -v p="$p" '
    index($1,p)==1 && (length($1)-length(p))%8==4 && length($1)<=length(p)+36' >original
cat "$offered" >>original
awk -F'\t' -v a="$left" -v z="$right" '
    {print}
    index($1,a)==1{print z substr($1,length(a)+1)"\t"$2}' original >both
if [[ ${3:-} == --rook ]];then
    f6=xc2c4b8c6b2b4c6b4d1c2b4a2a1a2f7f6
    sed "s/^$p/${f6}a2a7a8a7c2h7h8h7g1f3h7h2h1h2/" both >rook
    mv rook both
fi
replay both
# All routing keys use four-character moves. The nested strategy itself
# can contain promotions. combine regenerates every legal Black response.
awk -v p="$f6" '{for(i=length($1)-4;i>=length(p);i-=4)print substr($1,1,i)}' both |sort -u >parents
"$b/combine" parents both |awk -v p="$f6" '$1==p' >result
replay result
cat result
