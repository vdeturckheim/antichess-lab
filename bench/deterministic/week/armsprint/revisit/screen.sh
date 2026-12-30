#!/usr/bin/env bash
# Independent per-root screens, suitable for xargs -P. Input keys are
# complete legal histories, with Black to move at ply seven.
set -euo pipefail
export LC_ALL=C
[[ $# == 5 ]] || { echo 'usage: screen.sh WEEK_TOOLS KEYS DEST JOBS SLOTS' >&2;exit 2; }
w=$(realpath "$1")
src=$(cd "$(dirname "$0")" && pwd)
input=$(realpath "$2")
jobs=$4
export slots=$5
mkdir -- "$3"
cd "$3"
awk 'length($1)!=29 || !/^xc2c4b7b5c4b5d7d6/ || seen[$1]++ {exit 1} {print $1}' "$input" >keys
"$w/check" --positions <keys |awk '$3!="b"{exit 1}END{if(!NR)exit 1}'
bash "$src/../../routes/merge/nf3/next/build.sh" "$w" bin
mkdir runs
function trial {
    local k=$1
    ./bin/split "$k" black "$slots" 14 0 4 "runs/$k.gaps" >"runs/$k.trees" 2>"runs/$k.log"
    if [[ ! -s runs/$k.gaps ]];then
        awk -F'\t' -v k="$k" '$1==k' "runs/$k.trees" >"runs/$k.hit"
        [[ -s "runs/$k.hit" ]]
    fi
    touch "runs/$k.ok"
}
export -f trial
xargs -n1 -P"$jobs" bash -ec 'trial "$1"' _ <keys
: >hits
: >raw.csv
while read -r k;do
    [[ -f runs/$k.ok ]]
    cat "runs/$k.log" >>raw.csv
    if [[ -f runs/$k.hit ]];then cat "runs/$k.hit" >>hits;fi
done <keys
if [[ -s hits ]];then
    "$w/check" <hits >verified
    "$w/bits" <hits |cmp - verified
    awk '$2!=1{exit 1} {print}' verified
fi
awk -F, '{n+=$2; t+=$6; a+=$5==0}END{print NR,n,t,a+0}' raw.csv
touch DONE
