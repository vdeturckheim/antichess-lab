#!/usr/bin/env bash
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: assemble.sh WEEK_BIN PROOFS NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
input=$(realpath "$2")
mkdir "$3";cd "$3"
root=$(cat "$here/anchor")
kids(){ echo "$1"|"$bin/check" --positions|"$bin/expand"|cut -f1; }
# Check that these prefixes and every compulsory Black capture match.
a=${root}f2f4g5f4b4b5c7b5
b=${root}b4b5c7b5f2f4g5f4
c=${root}b4b5c7b5c1a3b5a3f2f4g5f4
printf '%s\n' "$a" "$b" >pair
printf '%s\n' "${a}c1a3b5a3" "${b}c1a3b5a3" "$c" >triple
for k in pair triple;do
    "$bin/check" --positions <"$k"|cut -f2|sort -u >"$k.fen"
    [[ $(wc -l <"$k.fen") == 1 ]]
done
while read -r k;do
    while [[ $k != "$root" ]];do
        [[ $k == "$root"* && ${#k} -ge $(( ${#root}+8 )) ]]
        [[ $(kids "${k:0: -4}") == "$k" ]]
        k=${k:0: -8}
    done
done <triple
awk -v a="$a" -v b="$b" -v c="$c" '
{ print }
index($1,b)==1 {print a substr($0,length(b)+1)}
index($1,b "c1a3b5a3")==1 {print c substr($0,length(b)+9)}' "$input" >expanded
# Parent prefixes include any promotion suffix. Each composed and copied
# proof still faces both full-history checks.
awk -v p="$root" '{
    k=$1
    if(index(k,p)!=1)exit 1
    while(length(k)>=length(p)){
        print k
        if(k==p)break
        k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
    }
    if(k!=p)exit 1
}' expanded|sort -u >parents
"$bin/combine" parents expanded >added
cat expanded added |awk '!seen[$1]++' >all
for v in check bits;do
    /usr/bin/time -f '%e %M' -o "$v.time" "$bin/$v" <all >"$v.tsv"
done
cmp check.tsv bits.tsv
for parent in "$root" "${root}b4b5c7b5" "$b" "$a" "${root}b4b5c7b5c1a3b5a3" "${b}c1a3b5a3" "${a}c1a3b5a3" "$c" "${root}f2f4g5f4" "${root}b4b5c7b5c1a3b5a3d2c2a3c2d1d7e8d7";do
  kids "$parent" |awk -v k="$parent" 'NR==FNR{won[$1]=$2;next}
     {if(won[$1]==1){n++;print $1 >>"keys"}else print $1 >>"open"
      m++} END{print k "\t" n+0 "\t" m}' check.tsv - >>counts
done
awk 'NR==FNR{want[$1]=1;next}$1 in want' keys all >selected
cat counts
