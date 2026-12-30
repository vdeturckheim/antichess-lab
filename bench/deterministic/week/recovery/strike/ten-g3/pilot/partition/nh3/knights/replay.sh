#!/usr/bin/env bash
# Check both forced captures, reconstruct the 19.Be2 strategy and replay
# every complete Black strategy at its original nineteenth-move history.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || exit 2
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/../..")
repo=$(realpath "$p/../../../../../../../..")
w=$(realpath "$1")
mkdir "$2";cd "$2"
root=$(cut -f1 "$d/../bb5.sign")
[[ $root == *g1h3h5h3g2h3e8d8a6b5 ]]
root=${root%a6b5}
printf '%s\n' "${root}b1a3" "${root}b1c3" |"$w/check" --positions |"$w/expand" |cut -f1 >forced
printf '%s\n' "${root}b1a3b4a3" "${root}b1c3b4c3" |cmp - forced
"$w/check" --positions <forced |"$w/expand" |cut -f1 |sort >legal
awk 'BEGIN{OFS="\t"}{print (NR-1)%4,$1,1,1}' legal |cmp - "$d/main"
key=${root}b1c3b4c3a6e2
"${CXX:-g++}" -O3 -I"$repo" -std=c++23 "$p/partition.cpp" -o partition
zstd -qdc "$d/plan.zst" |./partition "$key" black 240 4 >jobs
cmp "$d/jobs" jobs
mkdir full
for i in {0..3};do
    a=$d/rank$i
    bash "$p/unpack.sh" "$a/split/index" "$a/split/archive.zst" "parts/rank$i"
    bash "$p/unpack.sh" "$a/trial/index" "$a/trial/archive.zst" "prior/rank$i"
    while read -r n k other;do
        cmp <(sed -n "${n}p" "$d/main"|cut -f1,2) <(printf '%s\t%s\n' "$i" "$k")
        cat "prior/rank$i/$n.dag" >"full/$n.dag"
    done <"$a/trial/index"
    cat "$a/trial/index" >>index
done
cmp <(sed -n '114p' jobs|cut -f1-3) <(printf '0\t%s\t1\n' "$(cut -f1 "$d/request.tsv")")
cp "$d/repair.zst" parts/rank0/114.zst
printf '114\t%s\n' "$(cat "$d/repair.tsv")" >>parts/rank0/index
bash "$p/merge.sh" "$w" black "$key" 1 jobs parts rebuilt >one
test ! -e full/18.dag
cp rebuilt/parent/1.dag full/18.dag
printf '18\t%s\n' "$(cat one)" >>index
sort -n index |cut -f2- >expected
mkdir streams
i=0
while read -r n k rest;do ln "full/$n.dag" "streams/$((++i)).dag";done < <(sort -n index)
cut -f1,2 expected >manifest
"$w/verify-dag" streams <manifest >results.tsv
"$w/verify-dag-bits" streams <manifest |cmp - results.tsv
cmp expected results.tsv
awk 'NF!=6||$2!=1{exit 1}END{if(NR!=21)exit 1}' results.tsv
cut -f1 results.tsv >won
comm -23 legal won >open
printf '%s\n' "${root}b1a3b4a3a6e2" "${root}b1a3b4a3a6f1" "${root}b1c3b4c3a6f1" |cmp - open
cat won open |sort |cmp - legal
if [[ -e $d/results.tsv ]];then cmp results.tsv "$d/results.tsv";fi
cat one
touch VERIFIED
