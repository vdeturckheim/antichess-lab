#!/usr/bin/env bash
# Validate each exact incoming history. This is a coverage audit, never a parent verdict.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
h=xc2c4b7b5c4b5d7d6d1a4b8c6b5c6g8h6a4a7a8a7h2h3
a=${h}c8h3h1h3a7a2a1a2
b=${h}a7a2a1a2c8h3h1h3
stem=d8a8a2a8e8d7h3h6d7c6h6d6c7d6a8f8h8f8g2g4g7g5
x=${stem}f2f3f8h8f3f4g5f4g4g5h8d8e1f2
y=${stem}f2f4g5f4g4g5f8d8e1f2
zstd -dc "$d/../../trees.zst"|awk -F'\t' -v k="${a}${y}e7e5" 'index($1,k)==1 && length($1)==length(k)+4' >prior
[[ $(wc -l <prior) == 14 ]]
printf '%s\n' "$a$x" "$a$y" "$b$x" "$b$y" >histories
"$w/check" --positions <histories >incoming
cut -f2 incoming|awk 'NF!=6 || $1!="3r4/4pp1p/2kp4/6P1/5p2/8/1P1PPK2/1NB2BN1" ||
    $2!="b" || $3!="-" || $4!="-" || $5!=2 || $6!=16+(NR%2){exit 1}END{if(NR!=4)exit 1}'
expand(){
    "$w/check" --positions|"$w/expand"|cut -f1|sort
}
dag(){
    local id=$1 prefix=$2
    local src=$d/strategies/$id
    mkdir "$id"
    printf '%s\t1\n' "$prefix$id" >"$id/manifest"
    sed "s/^$a$x/$root/" "$src.sign" >"$id/expected"
    [[ $(wc -l <"$id/expected") == 1 ]]
    cut -f1,2 "$id/expected"|cmp - "$id/manifest"
    zstd -dc "$src.zst" >"$id/1.dag"
    "$w/verify-dag" "$id" <"$id/manifest" |cmp - "$id/expected"
    "$w/verify-dag-bits" "$id" <"$id/manifest" |cmp - "$id/expected"
    cat "$id/manifest" >>ledger
}
inspect(){
    local label=$1 root=$2
    local after=${root}e7e5
    mkdir "$label"
    cd "$label"
    sed "s/^$a$y/$root/" ../prior >small
    "$w/check" <small >array
    "$w/bits" <small|cmp - array
    cut -f1 small|cmp - <(cut -f1 array)
    awk 'NF!=3||$2!=1||$3<1{exit 1}END{if(NR!=14)exit 1}' array
    cut -f1,2 array >ledger
    for move in f2e3 f2g3 g5g6;do dag "$move" "$after";done
    echo "$after"|expand >legal
    [[ $(wc -l <legal) == 18 && $(wc -l <ledger) == 17 ]]
    { cut -f1 ledger; echo "${after}d2d4"; }|sort|cmp - legal
    printf '%s\n' "${after}d2d4" >gap
    expand <gap|cmp - <(echo "${after}d2d4e5d4")
    printf '%s\n' "${after}d2d4e5d4"|expand|cmp - <(echo "${after}d2d4e5d4c1f4")
    echo "$label passed both verifiers on 17 of 18 legal White moves. d4 remains open."
    cd ..
}
run(){
    case "$1" in
        1) inspect first-f3 "$a$x" ;;
        2) inspect first-f4 "$a$y" ;;
        3) inspect second-f3 "$b$x" ;;
        4) inspect second-f4 "$b$y" ;;
        *) exit 1 ;;
    esac
}
case ${JOBS:-1} in
    1) for task in 1 2 3 4;do run "$task";done;;
    2) (run 1;run 2) & pid=$!;run 3;run 4;wait "$pid";;
    4) run 1 & p1=$!;run 2 & p2=$!;run 3 & p3=$!;run 4;wait "$p1";wait "$p2";wait "$p3";;
    *) echo 'JOBS must be 1, 2 or 4' >&2;exit 2;;
esac
