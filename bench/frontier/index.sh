#!/usr/bin/env bash
set -euo pipefail
for suite in "$@";do
 d=build/frontier/$suite
 awk -F, 'NR==FNR{if($2=="win"||$2=="loss")k[$1]=1;next} {split($0,f,"\t");if(f[1] in k)print $0"\t"dir"/"f[1]".json"}' dir="$d" "$d/results.csv" "bench/frontier/results/$suite/input.tsv"
done
