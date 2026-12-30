#!/usr/bin/env bash
# Restore all 22 White proofs. No table files required.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/..")
repo=$(realpath "$p/../../../../../../../..")
w=$(realpath "$1")
mkdir "$2";cd "$2"
"${CXX:-g++}" -O3 -I"$repo" -std=c++23 "$p/partition.cpp" -o partition
key=$(head -1 "$d/g4plan" |cut -b1-250)
[[ ${key: -4} == h3h2 ]]
./partition "$key" white 20 4 <"$d/g4plan" >jobs
cmp jobs "$d/g4jobs"
for i in 0 1 2 3;do
    r=$d/rank$i
    bash "$p/unpack.sh" "$r/index" "$r/archive.zst" "rank$i"
done
bash "$p/merge.sh" "$w" white "$key" 1 jobs . joined >sign
cmp sign "$d/result.tsv"
cat sign
touch VERIFIED
