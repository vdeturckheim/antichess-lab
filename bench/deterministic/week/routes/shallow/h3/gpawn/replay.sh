#!/usr/bin/env bash
# Recheck signed strategies at two full histories before counting any evidence.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir -- "$3"
cd "$3"
h=xc2c4b7b5c4b5d7d6d1a4b8c6b5c6g8h6a4a7a8a7h2h3
a=${h}c8h3h1h3a7a2a1a2
b=${h}a7a2a1a2c8h3h1h3
stem=d8a8a2a8e8d7h3h6d7c6h6d6c7d6a8f8h8f8
k=$a$stem
g=${k}g2g4g7g5
f=${g}f2f4g5f4
pawn=${f}g4g5
r=${pawn}h7h5g5h6f8a8
printf '%s\n' "${k}g2g3" "${k}g2g4" >keys
printf '%s\n' "${k}g2g3c6c5" "${k}g2g4f8g8" "${f}e1f2" "${pawn}e7e5g5g6" "${r}b1a3" >expected
cut -f2 "$d/checked.tsv" |cmp - expected
cut -f1 "$d/checked.tsv" |cmp - <(printf '%s\n' kc5 rg8 kf2 g6 na3)
zstd -dc "$d/../data/simple.zst" |awk -F'\t' -v k="$k" 'index($1,k)==1 && length($1)==105 && substr($1,98,4)~/^g2g[34]$/' >prior
zstd -dc "$d/trees.zst" >trees
[[ $(wc -l <prior) == 10 && $(wc -l <trees) == 1581 ]]
cat prior trees >direct
cut -f1 direct|sort|uniq -d >dups
[[ ! -s dups ]]
for order in "$a" "$b";do
    sed "s/^$a/$order/" direct >cases
    "$w/check"<cases >array
    "$w/bits"<cases |cmp - array
    cut -f1 cases|cmp - <(cut -f1 array)
    awk 'NF!=3 || ($2!=1 && $2!=-1) || $3<1 || (NR<=10 && $2!=1){exit 1}' array
    sed "s/^$order/$a/" array >canonical
    if [[ $order == "$a" ]];then cp canonical rows; else cmp canonical rows;fi
done
cut -f2- "$d/checked.tsv" >dag
check_dag(){
    local id=$1 side=$2 order=$3 dir=$1.$4 key
    local mail=$w/verify-dag bits=$w/verify-dag-bits
    if [[ $side == white ]];then mail=$v/verify;bits=$v/verifybits;fi
    mkdir "$dir"
    awk -v id="$id" -v o="$order" -v a="$a" '$1==id && NF==7 && $3==1 {sub("^"a,o,$2);print $2"\t"$3"\t"$4"\t"$5"\t"$6"\t"$7}' "$d/checked.tsv" >"$dir/claim"
    [[ $(wc -l <"$dir/claim") == 1 ]]
    key=$(cut -f1 "$dir/claim")
    zstd -dc "$d/dag/$id.zst" >"$dir/1.dag"
    printf '%s\t1\n' "$key" >"$dir/manifest"
    "$mail" "$dir" <"$dir/manifest"|cmp - "$dir/claim"
    "$bits" "$dir" <"$dir/manifest"|cmp - "$dir/claim"
}
# Two independent sequences are optional on machines with enough memory.
proofs(){
    local order=$1 label=$2 id side
    for id in na3 rg8 kc5 kf2 g6;do
        case $id in kc5|rg8) side=white;; *) side=black;; esac
        check_dag "$id" "$side" "$order" "$label"
    done
}
if [[ ${PARALLEL:-0} == 1 ]];then
    proofs "$a" main & pid=$!
    proofs "$b" alternate
    wait "$pid"
else
    proofs "$a" main
    proofs "$b" alternate
fi
echo "Both 6th-move orders accepted by both engines"
bash "$d/coverage.sh" "$w" "$d" "$k"
