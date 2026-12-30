#!/usr/bin/env bash
# Verify the final reply and check the exact 17-child cover of 29...Ng5.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
x=$(sed -n '2p' "$here/../../rh4/rooks")h8g8h4g4g8g4
k=${x}c3c2h7g5
kids(){ echo "$1" |"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
dag(){
    local name=$1 path=$2 key=$3
    mkdir "$name"
    printf '%s\t1\n' "$key" >"$name/manifest"
    zstd -dc "$path/strategy.zst" >"$name/1.dag"
    for t in verify-dag verify-dag-bits;do
        "$week/$t" "$name" <"$name/manifest" >"$name/$t.sign"
        cmp "$name/$t.sign" "$path/sign"
    done
    awk -v k="$key" '$1!=k||$2!=-1||NF!=6{exit 1}END{if(NR!=1)exit 1}' "$path/sign"
    echo "$key" |"$week/check" --positions |awk '$3!="w"{exit 1}END{if(NR!=1)exit 1}'
    echo "${key%????}" >>covered
}
: >covered
dag re4 "$here" "${k}c1a1g4e4"
dag ne6 "$here/../rf4" "${k}a2a3g5e6"
# Recover fourteen direct trees plus the earlier transposition.
zstd -dc "$here/../proofs.zst" |awk -F '\t' -v a="${x}a2a4g4a4c3c2" -v k="$k" '
    index($1,k)==1 && length($1)==length(k)+4{print;n++}
    $1==a{
        if(sub(/"h7g5"/,"\"g4a4\"",$2)!=1)exit 1
        print k "a2a4\t" $2;alias++
    }
    END{if(n!=14||alias!=1)exit 1}' >trees
for t in check bits;do "$week/$t" <trees >"$t.tsv";done
cmp check.tsv bits.tsv
awk '$2!=1{exit 1}{print $1}END{if(NR!=15)exit 1}' check.tsv >>covered
"$week/check" --positions <covered |awk '$3!="b"{exit 1}END{if(NR!=17)exit 1}'
sort -u covered |cmp - <(kids "$k")
[[ $(kids "${k}c1a1g4e4"|wc -l) == 18 ]]
[[ $(kids "${k}c1a1g4e4a1e1") == "${k}c1a1g4e4a1e1e4e1" ]]
[[ $(kids "${k}c1a1g4e4a1e1e4e1"|wc -l) == 11 ]]
echo 'Black wins after 30.Ra1 Re4 and after all 17 White replies to 29...Ng5.'
