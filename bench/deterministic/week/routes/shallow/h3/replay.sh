#!/usr/bin/env bash
# No WDL, search or active service is used by this replay.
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
stem=d8a8a2a8e8d7h3h6d7c6h6d6c7d6a8f8h8f8
children(){
    echo "$1" |"$w/check" --positions |"$w/expand" |cut -f1|sort
}
expect(){
    local k=$1
    shift
    printf "%s\n" "$@"|sed "s/^/$k/"|sort >expected.moves
    children "$k"|cmp - expected.moves
}
# Coverage counts every played exclusion in this set only.
legal(){
    # Independent mailbox expansion of each Black choice at this cut.
    children "$1" >legal
    awk -v k="$1" 'length($1)==length(k)+4 && index($1,k)==1 {print $1}' checked |sort >excluded
    comm -13 legal excluded >illegal
    [[ ! -s illegal ]]
    comm -23 legal excluded >remain
    printf '%s\t%s\t%s\t%s\n' "$1" "$(wc -l <excluded)" "$(wc -l <legal)" "$(cut -c$((${#1}+1))- remain |paste -sd, -)" >>coverage
}
expect "$h" c8h3 a7a2
expect "${h}c8h3" h1h3 g1h3 g2h3
expect "${h}c8h3h1h3" a7a2
expect "${h}c8h3h1h3a7a2" a1a2 h3h6
expect "${h}a7a2" a1a2
expect "${h}a7a2a1a2" c8h3
expect "${h}a7a2a1a2c8h3" h1h3 g1h3 g2h3
expect "${a}d8a8" a2a8 h3h6
expect "${b}d8a8" a2a8 h3h6
# Bind the five histories to the actual unresolved siblings in the parent study.
awk -v k="$a$stem" 'index($1,k)==1 && $2=="missing"{print $1}' "$d/../open.tsv" >keys
printf '%s\n' e1d1 f2f3 f2f4 g2g3 g2g4 |sed "s/^/$a$stem/"|cmp - keys
children "$a$stem" >all13
[[ $(wc -l <all13) == 15 ]]
comm -23 keys all13 >bad
[[ ! -s bad ]]
zstd -qdc "$d/data/simple.zst" >simple
: >coverage
order(){
    local start=$1
    mkdir "$start"
    cd "$start"
    ln -s ../simple simple
    ln -s ../keys keys
    sed "s/^$a/$start/" simple >input
    "$w/check" <input >checked
    "$w/bits" <input |cmp - checked
    sed "s/^$a/$start/" "$d/simple.tsv" |cmp - checked
    awk -v h="$start" '$2!=1 || index($1,h)!=1{exit 1} END{if(NR!=46)exit 1}' checked
    while read -r move verdict;do
        k=${start}d8a8a2a8$move
        file=$d/data/$move.zst
        [[ $move =~ ^[a-h][1-8][a-h][1-8]$ ]]
        case "$verdict" in
          win)
            printf '%s\t1\n' "$k">manifest
            zstd -qdc "$file">1.dag
            "$v/verify" . <manifest >mail
            "$v/verifybits" . <manifest |cmp - mail
            sed "s/^$a/$start/" "$d/data/$move.sign" |cmp - mail
            awk -v k="$k" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' mail
            ;;
          *) exit 1 ;;
        esac
        printf '%s\t%s\n' "$k" "$verdict" >>checked
    done <"$d/attempts"
    legal "$start"
    [[ $(cat remain) == "${start}d8a8" ]]
    legal "${start}d8a8a2a8"
    while read -r key;do legal "$start${key#$a}";done <keys
    # The extra Ra8 sample contains Black wins on White move 14.
    zstd -qdc "$d/data/ra8.zst" |sed "s/^$a/$start/" >black
    "$w/check" <black >checked
    "$w/bits" <black|cmp - checked
    sed "s/^$a/$start/" "$d/ra8.tsv"|cmp - checked
    awk -v k="$start$stem" '$2!=1 || index($1,k)!=1{exit 1}END{if(NR!=17)exit 1}' checked
    legal "${start}${stem}f2f4f8a8"
    legal "${start}${stem}g2g4f8a8"
}
if [[ ${JOBS:-1} == 2 ]];then
    (order "$a") & pid=$!
    (order "$b")
    wait "$pid"
else
    (order "$a")
    (order "$b")
fi
cat "$a/coverage" "$b/coverage" >coverage
cat coverage
cmp "$d/coverage" coverage
