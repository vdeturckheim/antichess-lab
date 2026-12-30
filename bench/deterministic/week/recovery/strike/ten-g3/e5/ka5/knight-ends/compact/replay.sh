#!/usr/bin/env bash
# Independently verify this prefix or each of the three known move orders.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 || ( $# == 3 && $3 == --all ) ]]
d=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "$1")
mkdir "$2"
cd "$2"
base=$(cat "$d/../../root")
[[ $base == *b6a5d2c3g8e7 ]]
prefix=${base}g3g4a5b4c3b4h8d8
orders=("$prefix")
if [[ $# == 3 ]];then
    orders+=("${base%????????????}g8e7d2c3b6a5g3g4a5b4c3b4h8d8" "${base%????}a5b4c3b4g8e7g3g4h8d8")
fi
key=${prefix}g4g5e7g6e3e4d8d2c1d2g6e7
awk -v k="$key" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$d/verify.tsv"
zstd -qdc "$d/merged.zst" >1.dag
for order in "${orders[@]}";do
    sed "s/^$prefix/$order/" "$d/verify.tsv" >expected
    cut -f1,2 expected >manifest
    for tool in verify verifybits;do
        "$white/$tool" . <manifest |cmp - expected
    done
    cat expected
done >replayed
cat replayed
