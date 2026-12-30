#!/usr/bin/env bash
# Only the archived move streams and independent checkers are required.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
base=$(sed -n '2p' "$here/../../rh4/rooks")h8g8h4g4g8g4c3c2h7g5
kids(){ echo "$1" |"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
verify(){
    local name=$1 key=$2 sign=${3:--1} turn=${4:-w}
    mkdir "$name"
    printf '%s\t1\n' "$key" >"$name/manifest"
    zstd -dc "$here/$name.zst" >"$name/1.dag"
    for t in verify-dag verify-dag-bits;do
        "$week/$t" "$name" <"$name/manifest" >"$name/$t.tsv"
        cmp "$name/$t.tsv" "$here/$name.sign"
    done
    awk -v k="$key" -v s="$sign" '$1!=k||$2!=s||NF!=6{exit 1}END{if(NR!=1)exit 1}' "$here/$name.sign"
    echo "$key" |"$week/check" --positions |awk -v p="$turn" '$3!=p{exit 1}END{if(NR!=1)exit 1}'
}
f=${base}c1a1g4f4
new=${f}a1f1f4f1a2a3g5e6
old=${base}a2a3g5e6c1a1g4f4a1f1f4f1
printf '%s\n' "$old" "$new" |"$week/check" --positions |
    awk 'NR==1{b=$2 $3 $4 $5;c=$6}NR==2{if(b!=$2 $3 $4 $5||c!=0||$6!=1)exit 1}END{if(NR!=2)exit 1}'
verify transferred "$new"
zstd -dc "$here/rf4.zst" >trees
for c in check bits;do "$week/$c" <trees >"$c.tsv";done
cmp check.tsv bits.tsv
awk '$2!=1{exit 1}{print $1}END{if(NR!=17)exit 1}' check.tsv >known
{ cat known;echo "${f}a1f1"; } |sort -u |cmp - <(kids "$f")
[[ $(kids "${f}a1f1") == "${f}a1f1f4f1" ]]
echo '30...Rf4 wins against 17/18 replies. Verified 32.a3 Ne6 via the transferred subtree.'
e=${base}c1a1g4e4a1e1e4e1
f=${f}a1f1f4f1
: >e.known
echo "${f}a2a3" >f.known
while read -r name rook move rest;do
    [[ "$name" != name ]] || continue
    [[ "$rook" =~ ^[ef]$ && "$name" == "$rook-$move" && "$move" =~ ^[a-h][1-8][a-h][1-8]$ ]]
    k=${!rook}$move
    verify "$name" "$k" 1 b
    echo "$k" >>"$rook.known"
done <"$here/leaf.tsv"
while read -r name moves rest;do
    [[ "$name" != name ]] || continue
    [[ "$moves" =~ ^[a-h1-8]{8}$ ]]
    verify "$name" "$e$moves"
    echo "$e${moves:0:4}" >>e.known
done <"$here/extra.tsv"
: >gaps
for rook in e f;do
    kids "${!rook}" >all
    sort -u "$rook.known" >verified
    [[ $(wc -l <all) == 11 && $(comm -12 all verified |wc -l) == "$(wc -l <verified)" ]]
    echo "$rook-file capture covers $(wc -l <verified)/11"
    comm -23 all verified >>gaps
done
cmp gaps "$here/gaps"
