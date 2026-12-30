#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
cd "$2"
mkdir export
: >trees
for s in 0 1;do
    [[ $(wc -l <"run/$s.metrics") == $((2*$(wc -l <roots))) ]]
    awk '$10{print $1"\t"$3}' "run/$s.metrics" >"run/$s.solved"
    cut -f1 "run/$s.proofs" |cmp - <(cut -f1 "run/$s.solved")
    for p in 0 16;do
        f="run/$s.$p"
        paste "run/$s.solved" "run/$s.proofs" |awk -F'\t' -v p="$p" '$2==p {print $3"\t"$4}' >"$f.trees"
        "$w/check" <"$f.trees" >"$f.sign"
        "$w/bits" <"$f.trees" |cmp - "$f.sign"
        cat "$f.trees" >>trees
    done
    echo "$s $(cat "run/$s.time")" >>export/times
done
sort -k1,1 -k3,3n -k5,5n run/{0,1}.metrics |tr ' ' '\t' >export/raw.tsv
awk -F'\t' '!($1 in size)||length($0)<size[$1]{size[$1]=length($0);tree[$1]=$0}END{for(k in tree)print tree[k]}' trees |sort|zstd -q -12 -c >export/trees.zst
zstd -qdc export/trees.zst |"$w/check" >export/sign
zstd -qdc export/trees.zst |"$w/bits" |cmp - export/sign
wc -l export/{raw.tsv,sign}
touch DONE
