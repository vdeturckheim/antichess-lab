#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER
[[ $# == 3 ]] || { echo "usage: replay.sh WEEK_TOOLS WHITE_TOOLS NEW_DIRECTORY" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir "$3"
cd "$3"
read -r _ first < "$d/../thirteen"
read -r _ second < <(sed -n 2p "$d/../thirteen")
n=${first}f1h3c8h3
g=${second}f1h3h4g4h3g4f8e7
r=${n}h1g1
s=${r}h3a3b1a3
zstd -qdc "$d/trees.zst" >trees
"$w/check" <trees >signs
"$w/bits" <trees |cmp - signs
awk '$2!=1 {exit 1}' signs
mkdir base
i=0
while read -r label key;do
    i=$((i+1))
    printf '%s\t1\t0\n' "$key" >>base.man
    zstd -qdc "$d/$label.zst" >"base/$i.dag"
done < "$d/sources"
: >counts
: >missing
children(){
    echo "$1"|"$w/check" --positions|"$w/expand"|cut -f1
}
group(){
    local label=$1 k=$2
    children "$k" |awk -v id="$label" '{print id,$1}'
}
{
    group B14 "$n"
    group B15 "$g"
} >black
{
    group W14 "$r"
    group W15 "$s"
    group W16 "${s}h6g4g1g4"
} >white
x=xc2c4b7b5c4b5d7d6d1a4b8c6
cut -d' ' -f2 black |"$w/join" --forest "$x" /dev/null trees black.d >black.man
"$w/verify-dag" black.d <black.man >black.sign
"$w/verify-dag-bits" black.d <black.man |cmp - black.sign
cut -d' ' -f2 white |"$v/join" --forest "$r" /dev/null trees white.d base.man base >white.man
"$v/verify" white.d <white.man >white.sign
"$v/verifybits" white.d <white.man |cmp - white.sign
for color in black white;do
    paste -d' ' "$color" "$color.man" |awk '
        FILENAME==ARGV[1]{if($2!=1)exit 1;won[$1]=1;next}
        {if($2!=$3 || $4!=($2 in won))exit 1;tot[$1]++;n[$1]+=$4}
        END{for(id in n)print id,n[id],tot[id]}' "$color.sign" - |sort >>counts
    paste -d' ' "$color" "$color.man" |awk '$4==0 {print $1,$2}' >>missing
done
cat black.sign white.sign >verified
cat counts
for f in counts verified signs missing; do cmp "$d/$f" "$f";done
echo "PASS array and bitboard"
