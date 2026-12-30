#!/usr/bin/env bash
# Reuse King to a4/a5 after a rook move. Extract from verified parent strategies.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: alias.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN
k=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4h2g3h2a2a3f7f5c1g1h2g1bc3b4g1c5b4c5c8c7
b5=${k}c5b5
b4=${k}c5b4
zstd -dc "$here/c5b5.zst" >1.dag
printf '%s\t1\n' "$b5" >manifest
[[ $(head -1 1.dag) == g8d8 ]]
for dst in a4 a5;do
    u=${b5}g8d8b5$dst
    v=${b4}g8d8b4$dst
    printf '%s\n' "$u" "$v" |"$week/check" --positions >"$dst.positions"
    awk 'NR==1{pos=$2 $3 $4 $5 $6} NR==2{if($2 $3 $4 $5 $6!=pos)exit 1}END{if(NR!=2)exit 1}' "$dst.positions"
    echo "$v" >>targets
done
"$week/join" --forest "$b4" /dev/null /dev/null extracted manifest . <targets >status
awk '$2!=1||$3!=0{exit 1}END{if(NR!=2)exit 1}' status
cut -f1,2 status >alias.manifest
for c in verify-dag verify-dag-bits;do
    "$week/$c" extracted <alias.manifest >"$c.tsv"
done
cmp verify-dag.tsv verify-dag-bits.tsv
awk '$2!=1||NF!=6{exit 1}END{if(NR!=2)exit 1}' verify-dag.tsv
cat verify-dag.tsv
