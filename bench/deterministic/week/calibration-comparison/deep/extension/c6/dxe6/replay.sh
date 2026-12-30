#!/usr/bin/env bash
# Rebuild the compact coverage counts and verify the small graph conversions.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: replay.sh WHITE_CHECKERS WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
w=$(realpath "$1")
bin=$(realpath "$2")
mkdir "$3";cd "$3"
p=$(cat "$here/anchor")
q=${p}f2f4g5f4h2h4
a=${q}e8d7b4b5
b=${q}f4f3e2f3
kids(){ echo "$1"|"$bin/check" --positions|"$bin/expand"|cut -f1; }
[[ $(kids "${p}f2f4") == "${p}f2f4g5f4" ]]
[[ $(kids "${q}e8d7b4b5d7c6") == "${q}e8d7b4b5d7c6b5c6" ]]
mkdir small
for n in 1 2 3;do zstd -dc "$here/$n.zst" >small/$n.dag;done
for v in verify verifybits;do
    "$w/$v" small <"$here/manifest" >"$v.tsv"
    cmp "$here/graph.tsv" "$v.tsv"
done
"$w/verify" small --unfold 10000 <"$here/manifest" >unfolded
zstd -dc "$here/search.zst" >trees
cat trees unfolded >input
awk -v p="$p" '{
    k=$1
    if(index(k,p)!=1 || seen[k]++)exit 1
    while(length(k)>=length(p)){
        print k
        if(k==p)break
        k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
    }
    if(k!=p)exit 1
}' input |sort -u >parents
"$bin/combine" parents input >added
cat input added |awk '!seen[$1]++' >all
for v in check bits;do
    "$bin/$v" <trees |cmp - "$here/sign.tsv"
    /usr/bin/time -f '%e %M' -o "$v.time" "$bin/$v" <all >"$v.tsv"
done
cmp check.tsv bits.tsv
cmp check.tsv "$here/checked.tsv"
for key in "$q" "$a" "$b" "${a}d7c6b5c6" "${a}d7c6b5c6f4f3e2f3" "${b}g8f6g1h3";do
    kids "$key" |awk -v k="$key" 'NR==FNR{won[$1]=$2;next}
       {if(won[$1]==1){n++;print $1 >>"keys"}else print $1 >>"open"
        m++} END{print k "\t" n+0 "\t" m}' check.tsv - >>counts
done
cmp counts "$here/counts"
cmp open "$here/open"
cat counts
