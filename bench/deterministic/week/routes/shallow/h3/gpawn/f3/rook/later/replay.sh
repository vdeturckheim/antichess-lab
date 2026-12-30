#!/usr/bin/env bash
# Independent checks below d4. This only accounts for named branches.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir -- "$3"
cd "$3"
h=xc2c4b7b5c4b5d7d6d1a4b8c6b5c6g8h6a4a7a8a7h2h3
a=${h}c8h3h1h3a7a2a1a2
b=${h}a7a2a1a2c8h3h1h3
s=d8a8a2a8e8d7h3h6d7c6h6d6c7d6a8f8h8f8g2g4g7g5
x=${s}f2f3f8h8f3f4g5f4g4g5h8d8e1f2
y=${s}f2f4g5f4g4g5f8d8e1f2
t=e7e5d2d4e5d4c1f4
prefix=$a$x$t
old=${prefix}c6d7f4d6d7d6
zstd -dc "$d/king.zst" >small
zstd -dc "$d/tactics.zst" >tactics
[[ $(wc -l <small) == 11 && $(wc -l <tactics) == 23 ]]
expand(){
    "$w/check" --positions|"$w/expand"|cut -f1|sort
}
dag(){
    local name=$1 id=$2 k=$3 source=$4 target=$5 sign=$6
    local m=$w/verify-dag n=$w/verify-dag-bits
    if [[ $sign == -1 ]];then m=$v/verify;n=$v/verifybits;fi
    mkdir "$name"
    sed "s/^$source/$target/" "$d/$id.sign" >"$name/expected"
    printf '%s\t1\n' "$k" >"$name/manifest"
    cut -f1,2 "$name/expected"|cmp - <(printf '%s\t%s\n' "$k" "$sign")
    zstd -dc "$d/$id.zst" >"$name/1.dag"
    "$m" "$name" <"$name/manifest"|cmp - "$name/expected"
    "$n" "$name" <"$name/manifest"|cmp - "$name/expected"
}
recheck(){
    "$w/check" <"$1" >"$1.checked"
    "$w/bits" <"$1"|cmp - "$1.checked"
    cut -f1 "$1"|cmp - <(cut -f1 "$1.checked")
}
trials(){
    local k=$1 n=$2
    shift 2
    echo "$k"|expand >moves
    [[ $(wc -l <moves) == "$n" ]]
    for m in "$@";do
        grep -Fqx "$k$m" moves
        printf '%s\t1\n' "$k$m" >>claims
    done
}
inspect(){
    local label=$1 k=$2
    local u=${k}d4d3e2d3 r=${k}d4d3e2d3h7h6g5h6
    mkdir "$label";cd "$label"
    sed "s/^$prefix/$k/" ../tactics >lines
    recheck lines
    trials "$k" 21 c6b5 d6d5 d8b8 d8e8 d8g8
    trials "$u" 20 c6b5 c6b6 c6b7 d6d5 d8b8 d8e8 d8g8
    trials "$r" 18 c6b5 c6b6 c6b7 d6d5 d8b8 d8e8 d8h8 f7f5
    for p in "${k}d4d3" "${u}h7h6";do
        printf '%s\t1\n' "${p}f4d6" >>claims
        echo "$p"|expand >choices
        [[ $(wc -l <choices) == 2 ]]
        grep -Fqx "${p}f4d6" choices
    done
    printf '%s\t-1\n' "${k}c6d5f4d6d8d6g5g6" >>claims
    sort claims|cmp - <(cut -f1,2 lines.checked)
    dag rook kc5 "${k}c6c5f4d6d8d6g5g6" "$prefix" "$k" -1
    for mv in c6c5 c6c7 c6d5 c6d7;do
        local j="${k}${mv}f4d6" via="${mv:2}d6"
        echo "$k$mv"|expand|cmp - <(echo "$j")
        { echo "$j$via";if [[ "$mv" != c6d7 ]];then echo "${j}d8d6";fi; }|sort|cmp - <(echo "$j"|expand)
        local at=$j$via
        echo "$at"|"$w/check" --positions >>boards
        sed "s/^$old/$at/" ../small >trees
        recheck trees
        awk '$2!=1{exit 1}END{if(NR!=11)exit 1}' trees.checked
        dag "$mv" ke3 "${at}f2e3" "$old" "$at" 1
        echo "$at"|expand >all
        [[ $(wc -l <all) == 17 ]]
        { cut -f1 trees;cut -f1 "$mv/manifest";printf '%s\n' b2b3 f2f3 f2g2 g1h3 g5g6|sed "s/^/$at/"; }|sort|cmp - all
    done
    [[ $(cut -f2 boards|sort -u|wc -l) == 1 ]]
    echo "$label verified the exclusions and all four arrival orders after Kxd6."
    cd ..
}
run(){
    case "$1" in
        1) inspect first-f3 "$a$x$t" ;;
        2) inspect first-f4 "$a$y$t" ;;
        3) inspect second-f3 "$b$x$t" ;;
        4) inspect second-f4 "$b$y$t" ;;
        *) exit 1 ;;
    esac
}
case ${JOBS:-1} in
    1) for i in 1 2 3 4;do run "$i";done;;
    2) (run 1;run 2) & pid=$!;run 3;run 4;wait "$pid";;
    4) run 1 & p1=$!;run 2 & p2=$!;run 3 & p3=$!;run 4;wait "$p1";wait "$p2";wait "$p3";;
    *) exit 2;;
esac
