#!/usr/bin/env bash
# Inventory Black wins after 16.Nh3 Rxh3 17.gxh3 Kd8.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/..")
repo=$(realpath "$p/../../../../../../../..")
w=$(realpath "$1")
mkdir "$2";cd "$2"
"${CXX:-g++}" -O3 -I"$repo" -std=c++23 "$p/partition.cpp" -o partition
root=$(cut -f1 "$d/bb5.sign")
[[ $root == *g1h3h5h3g2h3e8d8a6b5 ]]
root=${root%a6b5}
key=${root}b6b7
zstd -qdc "$d/plan.zst" |./partition "$root" black 420 4 >all
awk -v k="$key" 'index($2,k)==1' all >jobs
cmp "$d/jobs" jobs
for i in {0..3};do
    r=rank$i
    bash "$p/unpack.sh" "$d/$r/index" "$d/$r/archive.zst" "$r"
done
bash "$p/merge.sh" "$w" black "$key" 1 jobs . pawn >sign
mkdir bishop
zstd -qdc "$d/bb5.zst" >bishop/1.dag
printf '%s\t1\n' "${root}a6b5" >bishop/manifest
"$w/verify-dag" bishop <bishop/manifest >bishop/sign
"$w/verify-dag-bits" bishop <bishop/manifest |cmp - bishop/sign
cmp bishop/sign "$d/bb5.sign"
"$w/check" <"$d/trees" >compact
"$w/bits" <"$d/trees" |cmp - compact
echo "$root" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
awk '$2!=1{exit 1}{print $1}END{if(NR!=10)exit 1}' sign bishop/sign compact |sort -u >won
test "$(wc -l <won)" == 10
test "$(wc -l <legal)" == 15
comm -23 legal won >open
cat won open |sort |cmp - legal
if [[ -f "$d/result.tsv" ]];then cmp "$d/result.tsv" sign;fi
cat sign
echo '10/15'
cat open
touch VERIFIED
