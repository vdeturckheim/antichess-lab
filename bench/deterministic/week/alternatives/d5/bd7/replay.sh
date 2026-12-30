#!/usr/bin/env bash
# Rebuild the scheduled probes and verify each stage against all three opening histories.
set -euo pipefail
export LC_ALL=C JOIN_COUNTER=1 JOIN_SELECT=1
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIRECTORY' >&2;exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
w=$(realpath "$1")
z=$(realpath "$2")
mkdir "$3";cd "$3"
t=$PWD
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search" "$week/recovery/forcing/chain.cpp" -o chain
stage(){
    local name=$1 trees=$2 graph=$3 reference=$4
    "$w/check" <"$trees" >"$name.sign"
    "$w/bits" <"$trees"|cmp - "$name.sign"
    "$z/join" --forest "$k" "$graph" "$trees" "$name.arms" <roots >"$name.map"
    sub "$reference"|cmp - "$name.map"
    if awk '$2{x++}END{exit !x}' "$name.map";then
        "$z/verify" "$name.arms" <"$name.map" >"$name.wins"
        "$z/verifybits" "$name.arms" <"$name.map"|cmp - "$name.wins"
        awk '$2==1{print $1}' "$name.map"|cmp - <(cut -f1 "$name.wins")
        awk '$2!=1||NF!=6{exit 1}END{if(!NR)exit 1}' "$name.wins"
    fi
    awk -v tag="$tag" -v i="$i" -v name="$name" 'NR==1 && $2{exit 1}
       $2==1{n++}END{print tag,i,name,NR,n+0}' "$name.map"
}
for tag in A B C D;do
    src=$d/$tag
    mkdir "$tag";cd "$tag"
    original=$(head -1 "$src/roots"|cut -c1-93)
    grep -Fxq "$original" "$d/../../d4/data/joins"
    for f in all graph extensions run2 select legs;do zstd -qdc "$src/$f.zst" >"$f";done
    i=0
    while read -r prefix;do
        i=$((i+1))
        mkdir "$i";cd "$i"
        sub(){ sed "s/^$original/$prefix/" "$1"; }
        sub "$src/roots" >roots
        k=$(head -1 roots)
        grep -Fxq "$k" "$d/../data/open.keys"
        for f in all graph extensions run2 select legs;do sub "../$f" >"$f";done
        stage baseline all graph "$src/manifest"
        "$t/chain" baseline.sign 7 85000 <roots >scheduled
        cmp scheduled extensions
        awk '!seen[$1]++' all run2 >second
        cat graph extensions|cut -f1|sort -u >graph2
        stage forced second graph2 "$src/run2.manifest"
        awk '!seen[$1]++' select second >third
        cat graph2 legs|"$w/join" --safe >graph3
        stage split third graph3 "$src/select.manifest"
        "$z/join" "$k" graph3 third parent >holes || test $? = 2
        test -s holes
        cd ..
    done <"$d/../../d4/data/joins"
    test "$i" = 3
    cd ..
done
