#!/usr/bin/env bash
# Check and concatenate the four-worker CUDA archives. Use a fresh directory.
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
runs=$(realpath "$2")
expected=$3
returned=$4
mkdir "$5"
cd "$5"
dual(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
: >batches
jobs=0
wins=0
for config in "$runs"/*.config;do
    prefix=${config%.config}
    read -r name side mode slots root _ <"$config"
    [[ $mode == cuda && ${prefix##*/} == "$name" ]]
    zstd -dcq "$prefix.keys.zst" >keys
    zstd -dcq "$prefix.replay.zst" >search
    : >search.sign
    if [[ -s search ]];then dual search;fi
    "$w/check" --positions <keys >boards
    awk -v root="$root" 'NR==FNR{
            if(index($1,root)!=1 || turn[$1]!="")exit 1
            turn[$1]=$3; n++;next
        }
        {if(!($1 in turn)||seen[$1]++ || ($2!=1 && $2!=-1))exit 1
         if((turn[$1]=="b")==($2==1))b++;else w++}
        END{print n,b+0,w+0}' boards search.sign >totals
    read -r total black white <totals
    got=$((black+white))
    awk -v n="$total" -v b="$black" -v w="$white" '
        NR!=1 || $3!=(b+w)"/"n || $6!=b || $8!=w || $10!=n-b-w {exit 1}
        END{if(NR!=1)exit 1}' "$prefix.coverage"
    awk -v n="$total" -v got="$got" '
        $1!=NR-1 || NF!=7 || $3!=0 || $4!="-" {exit 1}
        {total+=$2; m+=$5}
        END{if(NR!=4 || total!=n || m!=got)exit 1}' "$prefix.times"
    cat search >>batches
    jobs=$((jobs+total));wins=$((wins+got))
done
echo "replayed $wins/$jobs"
[[ $wins == "$returned" && $jobs == "$expected" ]]
