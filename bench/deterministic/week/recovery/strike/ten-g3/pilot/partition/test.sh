#!/usr/bin/env bash
# Offline regression. No tables, pilot search or GPU.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: test.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
mkdir "$2";cd "$2"
"${CXX:-g++}" -O3 -I"$repo" -std=c++23 "$d/partition.cpp" -o partition
key=$(cut -f1 "$d/seed.tsv")
zstd -qdc "$d/seed.zst" >plan
./partition "$key" black 1100 4 <plan >jobs
cmp jobs "$d/jobs"
reject() {
    if "$@" >reject.out 2>reject.err;then echo "unexpected success: $*" >&2;exit 1;fi
}
reject ./partition "$key" black 1100 0 <plan
{ head -1 plan;cat plan; } >duplicate
reject ./partition "$key" black 1100 4 <duplicate
reject ./partition "$key" black 1100 4 <<<"${key}a1a1"
# A missing opponent branch in the proposal must still get a job.
./partition xc2c4 white 1 4 <<<xc2c4c7c6 >partial
awk '$3!=1{exit 1}$4==0{empty++}END{if(NR!=20 || empty!=19)exit 1}' partial
mkdir -p missing/rank0
sed '$d' "$d/rank0/index" >missing/rank0/index
reject bash "$d/merge.sh" "$w" black "$key" 1 jobs missing rejected
test ! -e rejected/VERIFIED
bash "$d/merge.sh" "$w" black "$key" 1 jobs "$d" merged >split.tsv
for trial in split direct better;do
    file=merged/parent/1.dag
    if [[ $trial != split ]];then
        file=$trial.dag
        zstd -qdc "$d/$trial.zst" >"$file"
    fi
    bash "$week/gpu/narrow/exchange/connect.sh" "$w" "$trial" "$file" >"$trial.root"
    tail -1 "$trial/checked/verify-dag" >"$trial.sign"
    if [[ $trial == split ]];then cmp split.tsv split.sign;fi
    cat "$trial.sign" "$trial.root" |cmp - "$d/$trial.tsv"
    cat "$trial.root"
done
touch VERIFIED
