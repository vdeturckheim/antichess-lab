#!/usr/bin/env bash
# No external tables needed. Input is a fresh directory and compiled week tools.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
mapfile -t root <"$here/../rh4/rooks"
[[ ${#root[@]} == 4 ]]
kids(){ echo "$1" |"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
: >answers
for i in 1 2 3 4;do
    kids "${root[i-1]}" >"answers$i"
    [[ $(wc -l <"answers$i") == 17 ]]
    awk -v i="$i" -v r="${root[i-1]}" '$2==i && $1~/^t[1-4]/{print r $3}' "$here/search.tsv" |sort |cmp - "answers$i"
    cat "answers$i" >>answers
done
zstd -dc "$here/proofs.zst" >raw
x=${root[1]}h8g8h4g4g8g4
from=${x}a2a4g4a4c3c2
to=${x}c3c2h7g5a2a4
# Only the first move changes. Retain distinct replay contexts for both.
awk -F '\t' -v a="$from" -v b="$to" '$1==a{
    if(sub(/"h7g5"/,"\"g4a4\"",$2)!=1)exit 1
    print b "\t" $2
    n++
}END{if(n!=1)exit 1}' raw >transfer
cat raw transfer >proofs
for t in check bits;do
    "$week/$t" <proofs >"$t.tsv"
    cmp "$t.tsv" "$here/verified.tsv"
done
awk -v f="$from" -v t="$to" '$1==f||$1==t{if($3!=212759)exit 1;n++}
    $2!=1 || seen[$1]++{exit 1}{print $1}END{if(n!=2||NR!=316)exit 1}' check.tsv >keys
"$week/check" --positions <keys >positions
awk '$3=="w"{print $1}' positions >white
awk '$3=="b"{print $1}' positions >black
[[ $(wc -l <white) == 21 && $(wc -l <black) == 295 ]]
[[ $(grep -Fxf answers white |wc -l) == 11 ]]
# The first move after 28.Rf1 must promote, with five legal choices.
f=${root[0]}g3g2c1f1
for promotion in b k n q r;do echo "${f}g2f1$promotion";done |cmp - <(kids "$f")
for promotion in b n q r;do grep -Fxq "${f}g2f1$promotion" white;done
[[ $(kids "${root[1]}h8g8h4g4") == "${root[1]}h8g8h4g4g8g4" ]]
[[ $(kids "${root[1]}h8g8h4h2") == "${root[1]}h8g8h4h2g3h2" ]]
# Account for each of the 21 opponent wins by its own full history.
while read -r tag i s rest;do
    if [[ $rest == *white ]];then echo "${root[i-1]}$s";fi
done <"$here/search.tsv" |sort |cmp - <(sort white)
# The transferred position has two different quiet clocks.
printf '%s\n' "${from}h7g5" "${to}g4a4" |"$week/check" --positions |
    awk 'NR==1{b=$2 $3 $4 $5;c=$6}NR==2{if(b!=$2 $3 $4 $5||c==$6)exit 1}END{if(NR!=2)exit 1}'
: >dags
while read -r name suffix;do
    [[ $name =~ ^[a-z0-9-]+$ && $suffix =~ ^[a-h1-8]+$ ]]
    k=${root[1]}$suffix
    mkdir "$name"
    zstd -dc "$here/$name.dag.zst" >"$name/1.dag"
    printf '%s\t1\n' "$k" >"$name/manifest"
    for t in verify-dag verify-dag-bits;do
        "$week/$t" "$name" <"$name/manifest" >"$name/$t.tsv"
        cmp "$name/$t.tsv" "$here/$name.tsv"
    done
    awk -v k="$k" '$1!=k||$2!=-1||NF!=6{exit 1}END{if(NR!=1)exit 1}' "$name/verify-dag.tsv"
    echo "$k" |"$week/check" --positions |awk '$3!="w"{exit 1}END{if(NR!=1)exit 1}'
    echo "${k%????}" >>dags
done <"$here/dags"
cat black dags |sort -u >wins
: >gaps
while read -r i s total covered;do
    k=${root[i-1]}$s
    kids "$k" >all
    echo "$k" |"$week/check" --positions |awk '$3!="w"{exit 1}'
    [[ $(wc -l <all) == "$total" && $(comm -12 all wins |wc -l) == "$covered" ]]
    comm -23 all wins >>gaps
    printf '%s\t%s\t%d/%d\n' "$i" "$s" "$covered" "$total"
done <"$here/groups"
cmp gaps "$here/gaps"
echo 'Verified 316 trees and all DAGs. All four rook recapture positions remain open.'
