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
for branch in d1b3c7d5b3d5 d1b3c7e6b3e6 d2e3c7d5d1d5 d2e3c7e6d1d7;do
    [[ $(kids "$root${branch:0: -4}") == "$root$branch" ]]
done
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
for suffix in d1b3 d2e3 d1b3c7d5b3d5 d1b3c7e6b3e6 d2e3c7d5d1d5 d2e3c7e6d1d7 d1b3c7d5b3d5a8d8d5g5 d1b3c7e6b3e6f7e6b4b5;do
  parent=$root$suffix
  kids "$parent" |awk -v k="$parent" 'NR==FNR{won[$1]=$2;next}
     {if(won[$1]==1){n++;print $1 >>"keys"}else print $1 >>"open"
      m++} END{print k "\t" n+0 "\t" m}' check.tsv - >>counts
done
awk 'NR==FNR{want[$1]=1;next}$1 in want' keys all >selected
cat counts
