#!/usr/bin/env bash
set -euo pipefail
[[ $# == 5 ]]||{ echo 'usage: ne4.sh WEEK_BIN FOREST_BIN JOIN_BIN WHITE_DAG_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
forest=$(realpath "$2")
join=$(realpath "$3")
white=$(realpath "$4")
bc=$here/../..
mkdir "$5";cd "$5"
key=$(cat "$bc/anchor")a6c8d7c8g1h3f6e4
first=${key}f3e4
second=${first}e6e5h1h2
# The previous proof for 21...f5. Pin the exact source history.
[[ $(cat "$here/../shared/anchor") == "${second}f7f5e4f5e7e6" ]]
bash "$here/../pawns/closure/rise.sh" "$bin" "$forest" "$join" "$white" f5
echo "${second}f7f5" >leaves
# Twelve earlier wins after 20.fxe4 and five after 21.Rh2.
zstd -dc "$bc/wins.zst" |awk -F '\t' -v a="$first" -v b="$second" '
    (index($1,a)==1&&length($1)==length(a)+4)||
    (index($1,b)==1&&length($1)==length(b)+4){print}' >trees
for v in check bits;do "$bin/$v" <trees >"$v.tsv";done
cmp check.tsv bits.tsv
mkdir proof
zstd -dc "$bc/2.zst" >proof/1.dag
printf '%s\t1\n' "${first}c8d7" >manifest
for v in verify verifybits;do "$white/$v" proof <manifest >"$v.tsv";done
cmp verify.tsv verifybits.tsv
awk '$2!=1{exit 1}{print $1}END{if(NR!=17)exit 1}' check.tsv verify.tsv >>leaves
bash "$here/quick.sh" ne4 "$forest" new
cat new/keys >>leaves
for v in connect connectbits;do "$join/$v" "$key" <leaves >"$v.stats";done
cmp connect.stats connectbits.stats
cat connect.stats
