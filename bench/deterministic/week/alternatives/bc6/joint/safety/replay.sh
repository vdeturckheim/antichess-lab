#!/usr/bin/env bash
# White may choose a continuation. Black must have every legal reply covered
# except the explicitly unproved ...d5 edge one ply below the root.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN POLICY_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir "$3"
cd "$3"
root=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2c7c5d2c3d8c7b1a3c7h2h1h2b7b5a3b5
open=${root}d7d5
zstd -qdc "$d/wins.zst" >wins
for tool in check bits;do "$w/$tool" <wins >"$tool.tsv";done
cmp check.tsv bits.tsv
awk -F '\t' 'NF!=3||$2!=1||++seen[$1]>1{bad=1}{n+=$3;print $1} END{exit (bad||NR!=55||n!=1236)}' check.tsv >won
# ...d5 and ...d6 are followed by cxd6 (the former is en passant).
# Vary ...Bxh3 before ...exd6, before ...Bxf4 or after ...Bxf4.
for p in d7d5 d7d6; do
    for t in e7d6b5d6f8d6f2f4d6f4e3f4c8h3g1h3 e7d6b5d6f8d6f2f4c8h3g1h3d6f4e3f4 c8h3g1h3e7d6b5d6f8d6f2f4d6f4e3f4; do
        echo "${root}h7h6h2h6h8h6c3b4c5b4c4c5h6h3g2h3${p}c5d6$t"
    done
done >six
{ cat won six; echo "$open"; } |awk -v r="$root" '
    index($0,r)!=1||(length()-length(r))%4||++leaf[$0]!=1{bad=1;next}
    {
        for(k=$0; k!=r; k=substr(k,1,length(k)-4)){
            p=substr(k,1,length(k)-4)
            if(!edge[k]++) print p "\t" k
        }
    }
    END{for(p in leaf)for(k in edge)if(substr(k,1,length(k)-4)==p)bad=1;exit bad}
' |sort >edges
cut -f1 edges |sort -u >parents
"$w/check" --positions <parents |"$w/expand" |cut -f1 |sort >legal
cut -f2 edges |sort >selected
comm -23 selected legal >illegal
test ! -s illegal
# Parent length modulo eight is five when it is Black to move.
awk 'length()%8==1' legal |cmp - <(awk 'length()%8==1' selected)
awk -F '\t' 'length($1)%8==1 && ++n[$1]!=1 {bad=1} END{exit bad}' edges
"$w/check" --positions <six >positions
awk -F '\t' '$2!="4k1n1/5pp1/8/8/1p3P2/7N/8/5B2 b - - 0 21" {bad=1} END{exit (bad||NR!=6)}' positions
head -1 six |cmp - "$d/key"
# Countercheck White's alternatives on the first move order. After
# 19.f4 ...Bxf4 forces 20.exf4 ...Bxh3, with only 21.Bxh3 or 21.Nxh3.
anchor=$(head -1 six)
nineteen=${anchor:0:145}
bishop=${anchor%????}f1h3
zstd -qdc "$d/counters.zst" >nine
cat nine "$d/bishop.tsv" >counters
for tool in check bits;do "$w/$tool" <counters >"$tool.counters";done
cmp check.counters bits.counters
awk -F '\t' -v b="${bishop}f7f5" -v p="$nineteen" '
    NF!=3||$2!=-1||++seen[$1]>1{bad=1}
    NR==10{if($1!=b||$3!=10)bad=1;next}
    length($1)!=153||index($1,p)!=1||substr($1,150)!="c8h3"{bad=1}
    {print substr($1,1,149)}
    END{exit (bad||NR!=10)}
' check.counters >lost19
moves(){
    printf '%s\n' "$1" |"$w/check" --positions |"$w/expand" |cut -f1 |sort
}
{ cat lost19; printf '%s\n' "${nineteen}e3e4" "${nineteen}f2f4" "${nineteen}h3h4"; } |sort >choices
moves "$nineteen" |cmp - choices
moves "${nineteen}f2f4d6f4" |cmp - <(printf '%s\n' "${nineteen}f2f4d6f4e3f4")
moves "${anchor%????}" |cmp - <(printf '%s\n' "$bishop" "$anchor")
# The policy checkers follow the exact history before exploring every
# opponent reply, without relying on a repetition or a halfmove draw.
for tool in mail bits;do
    zstd -qdc "$d/black.zst" |"$v/$tool" "$anchor" black >"black.$tool"
    cmp "$d/black.stats" "black.$tool"
done
echo '19.f4 cannot force a White win. Nine other choices lose. 19.e4 and 19.h4 remain open.'
echo '55 checked White wins. Six histories reach the same board. 12...d5 excluded from this line.'
