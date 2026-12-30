#!/usr/bin/env bash
# No tables needed. Every DAG starts at the literal opening history.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
root=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4h2g3h2
kids(){ echo "$1" |"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
[[ $(kids "${root%????}") == "$root" ]]
[[ $(kids "$root"|wc -l) == 19 ]]
for s in a2a3f7f5c1g1 a2a4f7f5c1g1 c1a1f7f5a1g1 c1g1;do
    x=${root}${s}h2g1bc3d4
    [[ $(kids "$x") == "${x}g1d4" ]]
    printf '%s\t1\n' "${x}g1d4" >>manifest
done
for i in 1 2 3 4; do zstd -dc "$here/$i.zst" >"$i.dag";done
for c in verify-dag verify-dag-bits;do
    "$week/$c" . <manifest >"$c.tsv"
    cmp "$c.tsv" "$here/outcomes.tsv"
done
awk '$2!=-1||NF!=6{exit 1}END{if(NR!=4)exit 1}' "$here/outcomes.tsv"
zstd -dc "$here/support.zst" >trees
for c in check bits;do
    "$week/$c" <trees >"$c.tsv"
    cmp "$c.tsv" "$here/support.tsv"
done
awk -v k="$root" 'index($1,k)!=1||$2!=1||seen[$1]++{exit 1}END{if(NR!=20)exit 1}' "$here/support.tsv"
echo 'All four Bxd4 strategies and 20 additional Black wins checked.'
