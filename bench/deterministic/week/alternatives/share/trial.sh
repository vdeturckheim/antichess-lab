#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
tag=$1
bin=$2
tools=$3
key=$4
mode=$5
slots=$6
profile=${7:-16}
scale=${8:-4}
height=${9:-8}
side=${10:-black}
hist=xc2c4b8c6$key
unset D5_NO_SHARE WITNESS_POOL WITNESS_LOG DISCOUNT
[[ $mode != off ]] || export D5_NO_SHARE=1
mkdir -p "$tag"
job=$tag/$key.$mode
start=$(date +%s%N)
"$bin" "$hist" "$side" "$slots" "$profile" "$scale" "$height" "$job.gaps" >"$job.tsv" 2>"$job.log"
if [[ -s "$job.tsv" ]];then
    "$tools/check" <"$job.tsv" >"$job.sign"
    "$tools/bits" <"$job.tsv" |cmp - "$job.sign"
else
    : >"$job.sign"
fi
elapsed=$(( ($(date +%s%N)-start)/1000 ))
read -r _ pn dn hits <"$job.log"
IFS=, read -r _ expanded used kept pending seconds < <(tail -1 "$job.log")
awk -v key="$hist" -v mode="$mode" -v profile="$profile" -v scale="$scale" -v slots="$slots" -v height="$height" -v side="$side" -v pn="$pn" -v dn="$dn" -v hits="$hits" -v expanded="$expanded" -v used="$used" -v kept="$kept" -v pending="$pending" -v seconds="$seconds" -v us="$elapsed" '
BEGIN{OFS=","}
{n+=$3;if($1==key)sign=$2}
END{
    if(NR!=kept || ((sign!=0)!=(pending==0)))exit 1
    print key,mode,side,slots,profile,scale,height,expanded,used,hits,pn,dn,kept,pending,sign+0,n+0,seconds,us
}' "$job.sign" |tee "$job.csv"
