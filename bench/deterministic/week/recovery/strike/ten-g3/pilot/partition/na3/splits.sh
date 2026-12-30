#!/usr/bin/env bash
# Recreate the three cuts and compare every original job with its disposition.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]]||{ echo 'usage: splits.sh NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/..")
repo=$(realpath "$p/../../../../../../../..")
mkdir "$1";cd "$1"
"${CXX:-g++}" -O3 -I"$repo" -std=c++23 "$p/partition.cpp" -o partition
zstd -qdc "$d/plan.zst" >plan
check() {
    local file=$1 worker=$2 dir=$d/rank$3/$1
    awk -v r="$worker" '$1==r{print NR"\t"$2"\t"$3}' "$file" >assigned
    cut -f1-3 "$dir/index" >actual
    while read -r i;do
        [[ $i =~ ^[1-9][0-9]*$ ]]
        awk -v n="$i" 'NR==n{print n"\t"$2"\t"$3}' "$file" >>actual
    done <"$dir/pending"
    sort -n actual |cmp - assigned
}
split() {
    local key
    key=$(sed -n "${2}p" "$1"|cut -f2)
    grep "^$key" plan |./partition "$key" black "$3" 1 >"$4"
    check "$4" 0 "$5"
}
base=$(cut -f1 "$p/bb5/seed.tsv")
./partition "${base%a6b5}b1a3b4a3g1h3h5h3g2h3" black 450 4 <plan >na17
for i in 0 1 2 3;do check na17 "$i" "$i";done
split na17 1 39 ntry1 1
split na17 12 39 ntry12 2
split ntry1 1 2 mi1 1
split ntry1 9 2 mi9 0
split ntry1 12 2 mi12 3
split ntry12 3 2 mi3 2
wc -l na17 ntry* mi*
touch MATCHED
