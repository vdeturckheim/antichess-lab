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
zstd -dc "$here/../../qb3/wins.zst" | awk -v p="${root}d2e3c7d5d1d5" 'index($1,p)==1&&length($1)==length(p)+4' >prior
[[ $(wc -l <prior) == 9 ]]
cat "$input" prior |awk '!seen[$1]++' >witnesses
input=witnesses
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
}' "$input"|sort -u >parents
"$bin/combine" parents "$input" >added
cat "$input" added |awk '!seen[$1]++' >all
for v in check bits;do
    /usr/bin/time -f '%e %M' -o "$v.time" "$bin/$v" <all >"$v.tsv"
done
cmp check.tsv bits.tsv
for suffix in d2e3c7d5d1d5 d2e3c7d5d1d5a8d8d5g5 d2e3c7d5d1d5f7f6d5g8h8g8e3d2 d2e3c7e6d1d7e8d7 d2e3c7e6d1d7e8d7e3d3;do
  parent=$root$suffix
  kids "$parent" |awk -v k="$parent" 'NR==FNR{won[$1]=$2;next}
     {if(won[$1]==1){n++;print $1 >>"keys"}else print $1 >>"open"
      m++} END{print k "\t" n+0 "\t" m}' check.tsv - >>counts
done
awk 'NR==FNR{want[$1]=1;next}$1 in want' keys all >selected
cat counts
