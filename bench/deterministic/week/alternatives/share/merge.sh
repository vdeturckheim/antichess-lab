#!/usr/bin/env bash
# Compose only the two measured shared-state Black strategies.
set -euo pipefail
export LC_ALL=C
bin=$(realpath "$1")
cd "$2"
cat full/{d1a4,d1c2}.on.tsv deeper/*.on.tsv >pieces
cut -f1 pieces | awk '{
    k=$1
    while(length(k)>13){
        k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
        print k
    }
}' |sort -u >parents
"$bin/combine" parents pieces >merged
cat pieces merged |awk -F'\t' '
    /^xc2c4b8c6d1(a4|c2)/ && !seen[$1]++ {print}
' |sort -k1,1 |awk '
    !k || index($1,k)!=1 {print;k=$1}
' >branches
"$bin/check" <branches >branches.sign
"$bin/bits" <branches |cmp - branches.sign
