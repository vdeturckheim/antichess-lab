#!/usr/bin/env bash
# Run both verifiers on each separate full history.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 || $# == 3 ]]
d=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "$1")
if [[ $# == 3 ]];then derive=$(realpath "$3");fi
mkdir "$2";cd "$2"
mkdir empty
root=$(cat "$d/../../root")g3g4a5b4c3b4h8d8g4g5
for m in d8d3 d8d4;do
    f=$d/$m
    key=$root$m
    printf '%s\t1\n' "$key" >manifest
    zstd -qdc "$f/play.zst" >1.dag
    if [[ $m == d8d3 ]];then first=c1b2;else first=e3d4;fi
    [[ $(head -1 1.dag) == "$first" ]]
    if [[ $# == 3 ]];then
        zstd -qdc "$f/donors.zst" >donors
        rc=0
        WDL=$PWD/empty JOIN_SELECT=1 "$derive" "$key" donors /dev/null "$m" >"$m.gaps" || rc=$?
        [[ $rc == 2 ]]
        zstd -qdc "$f/plan.zst" |cmp - "$m/proposal"
        awk '{s=$3;gsub(/[^A-Za-z]/,"",s)}$2!="missing"||length(s)>4{exit 1}' "$m.gaps"
    fi
    for tool in verify verifybits;do
        "$white/$tool" . <manifest |cmp - "$f/verify.tsv"
    done
    awk -v k="$key" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$f/verify.tsv"
    cat "$f/verify.tsv"
done
