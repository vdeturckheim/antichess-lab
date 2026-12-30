#!/usr/bin/env bash
# Regenerate the exact parent from the second history in rh4.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
key=$(sed -n '2p' "$here/../../rh4/rooks")h8g8h4g4g8g4c3c2h7g5a2a3g5e6
printf '%s\t1\n' "$key" >manifest
echo "$key" |"$week/check" --positions >board
awk '$3!="w"{exit 1}END{if(NR!=1)exit 1}' board
"$week/expand" <board |cut -f1 |sort >legal
[[ $(wc -l <legal) == 16 ]]
for tag in '' direct-;do
    zstd -dc "$here/${tag}strategy.zst" >1.dag
    for c in verify-dag verify-dag-bits;do
        "$week/$c" . <manifest >"${tag}$c.tsv"
        cmp "${tag}$c.tsv" "$here/${tag}sign"
    done
    awk -v k="$key" '$1!=k||$2!=-1||NF!=6{exit 1}END{if(NR!=1)exit 1}' "${tag}verify-dag.tsv"
    mv 1.dag "${tag}verified.dag"
done
rook=${key}c1a1g4f4
zstd -dc "$here/rf4.zst" >partial
for c in check bits;do "$week/$c" <partial >"$c.tsv";done
cmp check.tsv bits.tsv
awk '$2!=1 {exit 1}{print $1}END{if(NR!=17)exit 1}' check.tsv >known
kids(){ echo "$1" |"$week/check" --positions |"$week/expand"|cut -f1 |sort; }
{ cat known;echo "${rook}a1f1"; } |sort -u |cmp - <(kids "$rook")
[[ $(kids "${rook}a1f1") == "${rook}a1f1f4f1" ]]
echo 'Black wins after 29.Kc2 Ng5 30.a3 Ne6 (16/16).'
