#!/usr/bin/env bash
# Reproduce the second split and transplant one independently proved prefix.
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_MATERIAL JOIN_REOPEN
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/..")
repo=$(realpath "$p/../../../../../../../..")
w=$(realpath "$1")
mkdir "$2";cd "$2"
"${CXX:-g++}" -O3 -I"$repo" -std=c++23 "$p/partition.cpp" -o partition
key=$(cut -f1 "$d/seed.tsv")
zstd -qdc "$d/bishop.zst" >plan
./partition "$key" black 780 4 <plan >jobs
cmp jobs "$d/bjobs"
for i in 0 1 2 3;do
    r=$d/rank$i
    bash "$p/unpack.sh" "$r/index" "$r/archive.zst" "rank$i"
done
install_result() {
    local number=$1 result=$2 rank
    rank=$(sed -n "${number}p" jobs |cut -f1)
    test ! -e "rank$rank/$number.zst"
    cmp <(sed -n "${number}p" jobs |cut -f2,3) <(cut -f1,2 "$result/sign")
    printf '%s\t%s\n' "$number" "$(cat "$result/sign")" >>"rank$rank/index"
    zstd -qc "$result/parent/1.dag" >"rank$rank/$number.zst"
}
# Job 58 failed during completion. Try smaller independent searches.
child=$(sed -n '58p' jobs |cut -f2)
grep "^$child" plan |./partition "$child" black 100 1 >smaller
cmp smaller "$d/b58single"
bash "$p/unpack.sh" "$d/fallback/index" "$d/fallback/archive.zst" fallback/rank0
bash "$p/merge.sh" "$w" black "$child" 1 smaller fallback repaired >children.tsv
install_result 58 repaired
# Rebuild the 17.Nd2 18.Ne2 subtree from all original jobs below it.
from=${key}h5b5b1d2b5b6g1e2
to=${key}h5b5g1e2b5b6b1d2
mkdir -p source/rank0
n=0
while read -r i rank history sign mass;do
    ((++n))
    printf '0\t%s\t%s\t%s\n' "$history" "$sign" "$mass" >>subset
    awk -v i="$i" -v n="$n" 'BEGIN{OFS="\t"}$1==i{$1=n;print}' "rank$rank/index" >>source/rank0/index
    ln "rank$rank/$i.zst" "source/rank0/$n.zst"
done < <(awk -v k="$from" 'index($2,k)==1{print NR,$0}' jobs)
bash "$p/merge.sh" "$w" black "$from" 1 subset source donor >>children.tsv
# Check the opposite order with its own repetition history.
mkdir -p other/parent
ln donor/parent/1.dag other/parent/1.dag
printf '%s\t1\n' "$to" >other/parent/manifest
"$w/verify-dag" other/parent <other/parent/manifest >other/sign
"$w/verify-dag-bits" other/parent <other/parent/manifest |cmp - other/sign
cat other/sign >>children.tsv
install_result 216 other
bash "$p/merge.sh" "$w" black "$key" 1 jobs . full >sign
if [[ -f "$d/result.tsv" ]];then cmp "$d/result.tsv" sign;cmp "$d/children.tsv" children.tsv;fi
cat sign
touch VERIFIED
