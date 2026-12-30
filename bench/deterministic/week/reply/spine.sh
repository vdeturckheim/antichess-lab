#!/usr/bin/env bash
# Audit the choices needed to obtain a Black win at one third move.
# Supply one full history ending with a White move and a checked-out book.
# The path alone is a proposal. Opponent siblings must each have evidence.
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
path=$2
book=$(realpath "$3")
mkdir "$4"
cd "$4"
[[ $path == xc2c4b7b5c4b5d7d6* && ${#path} -gt 21 ]]
root=${path:0:21}
echo "$path" |"$w/check" --positions >position
awk 'NR!=1 || $3!="b"{exit 1}' position
awk '{k=$1;while(length(k)>21){
    k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
    print k
}}' position >parents
"$w/check" --positions <parents >interior
awk '$3=="w"' interior |"$w/expand" |awk -v goal="$path" 'index(goal,$1)!=1{print $1}' |sort >siblings
{ cat siblings;echo "$path"; }|sort >required
awk -F'\t' 'FILENAME==ARGV[1]{need[$1];next} $1 in need' required "$book" >selected
: >signs
if [[ -s selected ]];then
    "$w/check" <selected >signs
    "$w/bits" <selected |cmp - signs
fi
awk '$2!=1' signs >refuted
cut -f1 signs |sort >seen
comm -23 required seen >missing
awk '{total+=$3}END{print NR,total+0}' signs >counts
echo "$root $(wc -l <siblings) $(wc -l <missing) $(wc -l <refuted) $(cat counts)"
if [[ -s missing || -s refuted ]];then exit 0;fi
"$w/combine" parents selected |awk -F'\t' -v k="$root" '$1==k' >complete.tsv
"$w/check" <complete.tsv >outcome
"$w/bits" <complete.tsv |cmp - outcome
awk -v k="$root" '$1!=k || $2!=1{exit 1}END{if(NR!=1)exit 1}' outcome
touch VERIFIED
