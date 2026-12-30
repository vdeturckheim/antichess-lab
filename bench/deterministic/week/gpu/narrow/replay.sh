#!/usr/bin/env bash
# Offline scheduling regression and independent proof replay.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
mkdir "$2";cd "$2"
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$d/choose.cpp" -o pick
check(){
    local f=$1 moves=$2 result=$3 key=$4
    mkdir "$f"
    zstd -qdc "$moves" >"$f/1.dag"
    printf '%s\t1\n' "$key" >"$f/manifest"
    for v in verify-dag verify-dag-bits;do
        "$w/$v" "$f" <"$f/manifest" >"$f/$v"
        cmp "$f/$v" "$result"
    done
    awk -v k="$key" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$result"
}
for case in 0.testRoll 1.testRoll 2.testRoll 3.testRoll 0.roll3;do
    prefix=$d/rank${case%.*}/${case#*.}
    key=$(head -1 "$prefix.expanded")
    width=5
    if [[ $case == 0.roll3 ]];then width=6;fi
    zstd -qdc "$prefix.scores.zst" >scores
    head -n "$(cat "$prefix.first")" scores >first
    : >empty
    ./pick "$key" empty empty "$width" >parents 2>stats
    echo "$key" |cmp - parents
    ./pick "$key" parents first "$width" >next 2>>stats
    cat parents next |cmp - "$prefix.expanded"
    ./pick "$key" "$prefix.expanded" scores "$width" >last 2>>stats
    test ! -s last
    check "$case" "$prefix.moves.zst" "$prefix.result" "$key"
    cat "$prefix.result"
done
[[ ${key:65} == b1a3 && $(head -1 0.roll3/1.dag) == e7e5 ]]
check child "$d/rank0/child.zst" "$d/rank0/child.sign" "${key}e7e5d2c3"
[[ $(head -1 child/1.dag) == d8h4 ]]
# Price and proof inputs must fail closed on malformed data.
if ./pick "$key" empty empty 4x >/dev/null 2>&1;then exit 1;fi
echo "$key 1 1 0 -2147483648" >bad
if ./pick "$key" empty bad 4 >/dev/null 2>&1;then exit 1;fi
mkdir broken
sed '$d' child/1.dag >broken/1.dag
for v in verify-dag verify-dag-bits;do
    if "$w/$v" broken <child/manifest >"broken/$v" 2>&1;then exit 1;fi
done
# Compare earlier, separately checked inventories against fresh legal moves.
root=${key:0:65}
pawn=$week/alternatives/bc6/pawn
echo "$root" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
awk -v k="$root" 'length($1)==69&&index($1,k)==1&&$2==1{print $1}' \
    "$pawn/black.sign" "$pawn/qc7/wins" "$d/rank0/roll3.result" |sort -u >proved
[[ $(wc -l <legal) == 21 && $(wc -l <proved) == 19 ]]
printf '%s\n' "${root}d2c3" "${root}g1e2" >open
cat open proved |sort |cmp - legal
cat open
touch VERIFIED
