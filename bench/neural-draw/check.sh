#!/usr/bin/env bash
set -euo pipefail
out=$1
awk -F, '
NR==FNR {
    if($2=="added"){correct[$1]=$4; hits[$1]=$7; loss[$1]=$9}
    next
}
$2=="v3" {
    d=$12-loss[$1]
    if($4!=correct[$1] || $8!=hits[$1] || d*d>1e-14)exit 1
    count++
}
END {if(count!=24)exit 1}' ../neural-six/results.csv "$out/results.csv"
for fold in rook other;do
    awk -F, -v fold="$fold" '
    NR==FNR {if(NR==2){correct=$4; hits=$12; loss=$6} next}
    $1==fold && $2=="weighted" {
        d=$12-loss
        if($4!=correct || $8!=hits || d*d>1e-14)exit 1
        count++
    }
    END {if(count!=1)exit 1}' "$out/$fold.csv" "$out/results.csv"
done
