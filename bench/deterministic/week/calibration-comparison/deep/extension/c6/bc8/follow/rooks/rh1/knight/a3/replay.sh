#!/usr/bin/env bash
# Verify each child of 32...Kc7 independently and regenerate the residual set.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
k=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4h2g3h2a2a3f7f5c1g1h2g1bc3b4
kids(){ echo "$1"|"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
[[ $(kids "${k}g1c5") == "${k}g1c5b4c5" ]]
p=${k}g1c5b4c5c8c7
kids "$p" >all
[[ $(wc -l <all) == 10 ]]
zstd -dc "$here/direct.zst" >trees
for c in check bits;do
    "$week/$c" <trees >"$c.tsv"
    cmp "$c.tsv" "$here/direct.tsv"
done
n=0
while read -r key value other;do
    n=$((n+1))
    [[ "$value" == 1 && "$key" == "$p"???? ]]
    printf '%s\t1\n' "$key" >>manifest
    zstd -dc "$here/${key#"$p"}.zst" >"$n.dag"
done <"$here/completed.tsv"
for c in verify-dag verify-dag-bits;do
    "$week/$c" . <manifest >"$c.tsv"
    cmp "$c.tsv" "$here/completed.tsv"
done
awk '$2!=1||a[$1]++{exit 1}{print $1}' check.tsv verify-dag.tsv |sort >covered
cmp covered all
echo 'Black wins against all ten replies to 32...Kc7.'
