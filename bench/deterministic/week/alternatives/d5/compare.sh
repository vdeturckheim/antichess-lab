#!/usr/bin/env bash
# Run both configurations of one binary against one known history.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
check=$(realpath "$2")
bits=$(realpath "$3")
key=$(sed -n '2p' "$p/../d4/data/joins")${4:-h3c8}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
printf 'sharing,expanded,used,revisits,certified,nodes,verified_us\n'
for mode in off on on off;do
    unset D5_NO_SHARE
    if [[ $mode == off ]];then export D5_NO_SHARE=1;fi
    start=$(date +%s%N)
    "$bin" "$key" white 84000000 0 0 6 gaps >rows 2>log
    nodes=0
    if [[ ! -s gaps ]];then
        "$check" <rows >sign
        "$bits" <rows |cmp - sign
        nodes=$(awk -v k="$key" 'NR!=1||$1!=k||$2!=1||$3<1{exit 1}{print $3}END{if(NR!=1)exit 1}' sign)
    fi
    us=$(( ($(date +%s%N)-start)/1000 ))
    awk -v m="$mode" -v n="$nodes" -v t="$us" 'BEGIN{OFS=","}
        NR==1{r=$4;FS=",";next}
        NR==2{print m,$2,$3,r,(n>0),n,t}
        END{if(NR!=2)exit 1}' log
done
