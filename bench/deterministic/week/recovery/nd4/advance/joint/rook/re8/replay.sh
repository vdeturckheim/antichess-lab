#!/usr/bin/env bash
# Replay from the first complete history. No tables, solver or GPU.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../../../../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
mkdir "$2"
cd "$2"
root=$(awk 'NR==1{print $1}' "$d/histories")
cut=$(cut -f1 "$d/patch.tsv")
[[ $cut == "$root"* ]]
zstd -qdc "$d/gpu.zst" >tree
"$w/check" <tree >sign
"$w/bits" <tree |cmp - sign
awk -v k="${cut}c8e8" '$1!=k || $2!=-1 || NF!=3 {exit 1}END{if(NR!=1)exit 1}' sign
check(){
    local dir=$1 expected=$2
    for v in verify-dag verify-dag-bits;do
        "$w/$v" "$dir" <"$dir/manifest" >"$dir/$v.tsv"
        cmp "$dir/$v.tsv" "$expected"
    done
}
mkdir patch
zstd -qdc "$d/patch.zst" >patch/1.dag
printf '%s\t1\n' "$cut" >patch/manifest
check patch "$d/patch.tsv"
[[ $(head -1 patch/1.dag) == c8e8 ]]
zstd -qdc "$d/risk.zst" >risk
awk -v k="$cut" 'NR==22 && ($1!=k || $8!="c8a8"){exit 1}
    !$6 {if($3!=4)exit 1; ++n} END{if(n!=20 || NR!=1202)exit 1}' risk
mkdir full
"${CXX:-g++}" -O3 -std=c++23 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
zstd -qdc "$d/choices.zst" | ./ranks decode black "$root" >full/1.dag 2>counts
cmp counts "$d/counts"
echo "$(head -1 "$d/digests")  full/1.dag" |sha256sum -c -
printf '%s\t1\n' "$root" >full/manifest
check full "$d/result.tsv"
awk -v k="$root" '$1!=k || NF!=6 || $2!=-1 || $4!=86653375{exit 1}END{if(NR!=1)exit 1}' full/verify-dag.tsv
cat full/verify-dag.tsv
touch VERIFIED
