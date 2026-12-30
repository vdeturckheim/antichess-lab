#!/usr/bin/env bash
# Invoked by replay.sh in the directory of independently checked records.
set -euo pipefail
export LC_ALL=C
w=$1 d=$2 k=$3
g=${k}g2g4g7g5
f=${g}f2f4g5f4
pawn=${f}g4g5
r=${pawn}h7h5g5h6f8a8
expand(){
    "$w/check" --positions|"$w/expand"|cut -f1|sort
}
require(){
    grep -Fqx "$1" "$2"
}
expand <keys >all13
comm -23 all13 <(cut -f1 prior|sort) >screen13
[[ $(wc -l <screen13) == 36 ]]
expand <screen13 >all14
awk -v g="$g" 'index($1,g)==1 && substr($1,106)~/^(e1d1|f2f3|f2f4)$/' all14 >selected14
[[ $(wc -l <selected14) == 3 ]]
expand <selected14 >black14
expand <black14 >all15
require "$pawn" all15
printf '%s\n' "$pawn"|expand >black15
expand <black15 >all16
require "${pawn}e7e5d2d3" all16
printf '%s\n' "${pawn}e7e5d2d3"|expand >counter
awk -v p="$pawn" 'index($1,p)==1 && substr($1,118)~/^(c6b6|c6d5|f8d8)e1f2$/' all16 >selected16
[[ $(wc -l <selected16) == 3 ]]
expand <selected16 >black16
expand <black16 >all17
require "${pawn}h7h5g5h6" all16
printf '%s\n' "${pawn}h7h5g5h6"|expand >rook16
require "$r" rook16
printf '%s\n' "$r"|expand >rook17
require "${r}e1f2" rook17
printf '%s\n' "${r}e1f2"|expand >black17
require "${r}e1f2e7e5" black17
printf '%s\n' "${r}e1f2e7e5"|expand >rook18
{
    cat all14 all15 all16 counter all17
    grep -v 'b1a3$' rook17
    grep -v 'b1a3$' rook18
} |sort >screened
[[ $(wc -l <screened) == 2417 ]]
zstd -dc "$d/trials.csv.zst"|cut -d, -f1 |cmp - screened
comm -23 <(cut -f1 trees|sort) screened >foreign
[[ ! -s foreign ]]
cat rows dag |awk '{black=(length($1)%8==5 ? $2:-$2); print $1,black}' >results
# This ledger measures direct checked children. A missing proof stays unknown.
cat all13 all14 all15 all16 counter all17 rook17 rook18 |sort -u >edges
awk '
    FILENAME==ARGV[1]{if($1 in win)exit 1;win[$1]=$2; next}
    {key=substr($1,1,length($1)-4); count[key]++;seen[$1]++
     if(win[$1]==1)black[key]++
     else if(win[$1]==-1)white[key]++
     else rest[key]=rest[key] " " substr($1,length($1)-3)}
    END{for(i in win)if(win[i]!=0 && seen[i]!=1)exit 1
        for(k in count)printf "%s\t%d\t%d\t%d\t%s\n",k,count[k],black[k],white[k],substr(rest[k],2)}
' results edges|sort >coverage
{
    for key in "${k}g2g3" "${k}g2g4" "${k}g2g3h7h5" "$g" "$f" "${pawn}e7e5" "${pawn}e7e5d2d3" "$r" "${r}e1f2e7e5";do
        awk -v k="$key" '$1==k{print;found=1}END{exit !found}' coverage
    done
} >summary
cmp summary "$d/summary.tsv"
cat summary
