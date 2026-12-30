#!/usr/bin/env bash
# Reconstruct 29.a3 from verified children at different depths.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: join.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
base="$here/../last"
rd=$(realpath "$here/../../..")
mkdir "$2";cd "$2"
unset JOIN_SELECT JOIN_COUNTER JOIN_REOPEN JOIN_SKIP JOIN_LOG_SKIP
key=$(sed -n '2p' "$rd/../rh4/rooks")h8g8h4h2g3h2a2a3
r=${key}f7f5
p=${r}c1g1h2g1b
s=${p}c3b4g1c5b4c5c8c7
kids(){ echo "$1"|"$week/check" --positions|"$week/expand" |cut -f1 |sort; }
[[ $(kids "$r" |wc -l) == 18 && $(kids "$p" |wc -l) == 10 ]]
[[ $(kids "${p}c3b4g1c5") == "${p}c3b4g1c5b4c5" ]]
{
    zstd -dc "$rd/proofs.zst" |awk -v r="$r" 'index($1,r)==1&&length($1)==length(r)+4{print;n++}END{if(n!=17)exit 1}'
    zstd -dc "$base/support.zst" |awk -v p="$p" 'index($1,p)==1{print;n++}END{if(n!=5)exit 1}'
    zstd -dc "$base/knight.zst" |awk -v p="$p" 'index($1,p)==1&&$1!=p "c3b4h7g5"{print;n++}END{if(n!=3)exit 1}'
    zstd -dc "$here/direct.zst"
} >trees
mkdir inputs
printf '%s\t1\n' "${p}c3d4g1d4" >inputs/manifest
zstd -dc "$base/1.zst" >inputs/1.dag
n=1
while read -r k value others;do
    [[ $value == 1 && $k == "$s"???? ]]
    n=$((n+1))
    printf '%s\t1\n' "$k" >>inputs/manifest
    zstd -dc "$here/${k#"$s"}.zst" >"inputs/$n.dag"
done <"$here/completed.tsv"
[[ $n == 7 ]]
"$week/join" "$key" /dev/null trees joined inputs/manifest inputs >gaps
[[ ! -s gaps && $(head -1 joined/1.dag) == f7f5 ]]
printf '%s\t1\n' "$key" >joined/manifest
for c in verify-dag verify-dag-bits;do
    "$week/$c" joined <joined/manifest >"joined/$c.tsv"
done
cmp joined/verify-dag.tsv joined/verify-dag-bits.tsv
awk -v k="$key" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' joined/verify-dag.tsv
cat joined/verify-dag.tsv
