#!/usr/bin/env bash
# Combine two transferred replies, the old Bxd4 graph and two new Ng5 graphs.
set -euo pipefail
[[ $# == 4 ]] || { echo 'usage: join.sh WEEK_BIN TRANSFER_DIR PAIR_DIR NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
swap=$(realpath "$2")
pair=$(realpath "$3")
mkdir "$4";cd "$4"
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN JOIN_LOG_SKIP
k=$(sed -n '2p' "$here/../../../../../rh4/rooks")h8g8h4h2g3h2c1a1
parent=${k}f7f5
p=${parent}a1g1h2g1b
kids(){ echo "$1"|"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
[[ $(kids "$parent"|wc -l) == 18 && $(kids "$p"|wc -l) == 11 ]]
[[ $(kids "${p}c3d4") == "${p}c3d4g1d4" ]]
{
    zstd -dc "$here/../../../../proofs.zst"|awk -v k="$parent" 'index($1,k)==1&&length($1)==length(k)+4{print;n++}END{if(n!=17)exit 1}'
    zstd -dc "$here/../../last/support.zst"|awk -v k="$p" 'index($1,k)==1&&length($1)==length(k)+4{print;n++}END{if(n!=6)exit 1}'
} >trees
mkdir dag
zstd -dc "$here/../../last/3.zst" >dag/1.dag
ln -s "$swap/targets/2.dag" dag/2.dag
ln -s "$swap/targets/3.dag" dag/3.dag
ln -s "$pair/b4.dag" dag/4.dag
ln -s "$pair/c2.dag" dag/5.dag
printf '%s\t1\n' "${p}c3d4g1d4" "${p}c3b2" "${p}c3b3" "${p}c3b4" "${p}c3c2" >dag/manifest
"$week/join" "$k" /dev/null trees joined dag/manifest dag >gaps
[[ ! -s gaps && $(head -1 joined/1.dag) == f7f5 ]]
printf '%s\t1\n' "$k" >joined/manifest
for c in verify-dag verify-dag-bits;do
    "$week/$c" joined <joined/manifest >"joined/$c.tsv"
done
cmp joined/verify-dag.tsv joined/verify-dag-bits.tsv
awk -v k="$k" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' joined/verify-dag.tsv
cat joined/verify-dag.tsv
