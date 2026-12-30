#!/usr/bin/env bash
# Rebuild both White partitions from the pilot plans, then verify the parents.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]||{ echo 'usage: replay.sh WHITE_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/..")
repo=$(realpath "$p/../../../../../../../..")
w=$(realpath "$1")
mkdir "$2";cd "$2"
"${CXX:-g++}" -O3 -I"$repo" -std=c++23 "$p/partition.cpp" -o partition
base=xc2c4c7c6b1c3b7b5c3b5c6b5c4b5d8a5a1b1a5d2e1d2c8a6b5a6b8a6b1a1a6c7b2b4g7g5d1b3c7e6b3e6d7e6f2f4g5f4h2h4e8d7b4b5f4f3e2f3a7a6b5a6a8a6f1a6g8f6a6f1
for n in 0 2;do
    if [[ $n == 0 ]];then key=${base}f6g8;else key=${base}d7d6;fi
    zstd -qdc "$d/alt$n.zst" |./partition "$key" white 435 4 >jobs$n
    cmp jobs$n "$d/jobs$n"
    for rank in 0 1 2 3;do
        dir=work$n/rank$rank
        bash "$p/unpack.sh" "$d/rank$rank/p$n.index" "$d/rank$rank/p$n.zst" "$dir"
    done
    bash "$p/merge.sh" "$w" white "$key" 1 "jobs$n" "work$n" "result$n" >>results
done
cmp "$d/results" results
# Check each witness under both full histories. Only the original pawn
# double step changes. Neither the en passant right nor the clock is assumed.
mkdir both
zstd -qdc "$d/kc6.zst" >both/3.dag
cp result0/parent/1.dag both/1.dag
cp result2/parent/1.dag both/2.dag
for n in 1 2 3;do ln both/$n.dag both/$((n+3)).dag;done
for prefix in "$base" "${base/a7a6b5a6/a7a5b5a6}";do
    for m in f6g8 d7d6 d7c6;do printf '%s\t1\n' "$prefix$m";done
done >both/manifest
"$w/verify" both <both/manifest >all.tsv
"$w/verifybits" both <both/manifest |cmp - all.tsv
cut -f1,2 all.tsv |cmp - both/manifest
head -2 all.tsv |cmp - results
if [[ -f "$d/all.tsv" ]];then cmp "$d/all.tsv" all.tsv;fi
cat all.tsv
touch VERIFIED
