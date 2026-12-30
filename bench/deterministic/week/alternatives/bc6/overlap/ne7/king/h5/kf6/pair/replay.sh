#!/usr/bin/env bash
# Decode one archive. Also recheck the second order with its own clock.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_DAG_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../../../../../..")
repo=$(realpath "$week/../../..")
white=$(realpath "$1")
mkdir "$2"
cd "$2"
"${CXX:-g++}" -O3 -std=c++23 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
check(){
    for v in verify verifybits;do
        "$white/$v" "$1" <"$1/manifest" >"$1/$v.tsv"
        cmp "$1/$v.tsv" "$2"
    done
}
decode(){
    local n=$1 key
    key=$(cut -f1 "$d/$n.sign")
    mkdir "$n"
    zstd -qdc "$d/$n.zst" | ./ranks decode white "$key" >"$n/1.dag" 2>"$n/count"
    cmp "$n/count" "$d/count$n"
    printf '%s\t1\n' "$key" >"$n/manifest"
    check "$n" "$d/$n.sign"
    awk -v k="$key" '$1!=k || NF!=6 || $2!=1{exit 1}END{if(NR!=1)exit 1}' "$n/verify.tsv"
}
decode 13
mkdir swap
printf '%s\n' b8c7 d4d5 |cmp - <(head -2 13/1.dag)
{ printf '%s\n' d4d5 b8c7;tail -n +3 13/1.dag; } >swap/1.dag
cp 13/manifest swap/manifest
check swap "$d/13.sign"
cat 13/verify.tsv
touch VERIFIED
