#!/usr/bin/env bash
# Reduce shipped logs only. Per-position rows can overlap across runs.
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")"
echo 'wave rounds queries returned aliases internal shallow cpu_jobs cpu_steps cut_queries cut_verified proposed selected roots_open replies_left'
for wave in 2 3 4 5;do
    dir=v$wave
    if [[ $wave == 2 ]];then dir=.;fi
    a=$(awk 'FNR==1{next} NF!=11{exit 1}{n++;a+=$4;b+=$5;c+=$6;d+=$7;e+=$8}
        END{print n,a,b,c,d,e}' {A,B,C,D}/"$dir"/rounds.tsv)
    b=$(awk 'NF!=11 || $4{exit 1}{n++;s+=$3}END{print n,s}' {A,B,C,D}/"$dir"/reports)
    c=$(awk 'FNR==1{next} NF!=12{exit 1}{n+=$3;v+=$6}END{print n,v}' {A,B,C,D}/"$dir"/gpu.tsv)
    d='- -'
    if [[ $wave -ge 4 ]];then
        d=$(awk 'NF!=4{exit 1}{n+=$3;v+=$4}END{print n,v}' {A,B,C,D}/"$dir"/switches.tsv)
    fi
    cat {A,B,C,D}/"$dir"/roots.tsv |sort |cmp - roots.tsv
    e=$(awk '{n+=!$2;r+=$6}END{print n,r}' roots.tsv)
    echo "$wave $a $b $c $d $e"
done
