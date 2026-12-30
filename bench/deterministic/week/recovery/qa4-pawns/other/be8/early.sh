#!/usr/bin/env bash
# Inspect all deviations on Black moves 12 through 14 in the 12.b4 branch.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 && $2 =~ ^[0-3]$ ]]
w=$(realpath "$1"); rank=$2; owner=$(realpath "$3")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$4";cd "$4"
for i in 93 101 109;do
 head -1 "$d/../open"|cut -c1-$i
done >roots
"$w/check" --positions <roots |"$w/expand"|cut -f1|sort >all
test "$(wc -l <all)" = 69
awk -v r="$rank" '(NR-1)%4==r' all >selected
"$w/check" --positions <selected |awk '$3!="w"{exit 1}{print $0"\t-1"}' >tasks
SCOUT_POLICY=counter128 SCOUT_PARENTS=0 "$w/scout" "$owner" "$w/check" "$w/bits" gpu 96000,740000,6200000 <tasks >gpu.log
cat gpu/proofs.tsv >raw
awk 'FILENAME==ARGV[1]{s[$1]=1;next}!s[$1]' raw selected >todo
j=0
while read -r a;do
 j=$((j+1))
 "$w/jobs/split" "$a" white 12500000 14 5 3 leg.$j >>raw 2>>cpu.csv
 wc -l leg.$j
done <todo
if [[ -s raw ]];then
 # A split on an earlier move can contain a later target as a subtree.
 awk '!used[$1]++' raw >unique
 "$w/check" <unique >signs
 "$w/bits" <unique|cmp - signs
 awk 'NR==FNR{s[$1]=$2;next}{print substr($1,94),s[$1]+0}' signs selected
fi
touch COMPLETE
