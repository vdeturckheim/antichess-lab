#!/usr/bin/env bash
# Assemble the five solved king branches and public earlier archives.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: join.sh WEEK_BIN FIVE_DIR NEW_DIR' >&2;exit 2; }
export LC_ALL=C
dir=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
five=$(realpath "$2")
mkdir "$3";cd "$3"
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN JOIN_LOG_SKIP
k=$(sed -n '2p' "$dir/../../../../rh4/rooks")h8g8h4h2g3h2
kc=${k}c3c2
parent=${kc}f7f5
p=${parent}c1g1h2g1b
kids(){ echo "$1"|"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
[[ $(kids "$parent" |wc -l) == 17 && $(kids "$p" |wc -l) == 11 ]]
{
    zstd -dc "$dir/../../../proofs.zst" |awk -v k="$parent" 'index($1,k)==1&&length($1)==length(k)+4{print;n++}END{if(n!=16)exit 1}'
    zstd -dc "$dir/../last/support.zst" |awk -v k="$p" 'index($1,k)==1&&length($1)==length(k)+4{print;n++}END{if(n!=4)exit 1}'
    zstd -dc "$dir/../last/knight.zst" |awk -v from="${k}a2a3f7f5c1g1h2g1bc3c2h7g5" -v to="${p}a2a3h7g5" '
      $1==from{print to "\t" $2;n++}END{if(n!=1)exit 1}'
} >trees
mkdir dag
zstd -dc "$dir/../a3/c2.zst" >dag/1.dag
printf '%s\t1\n' "${p}a2a4" >dag/manifest
i=1
for s in b1 b2 b3 c1 d1;do
    i=$((i+1))
    ln -s "$five/$s.dag" "dag/$i.dag"
    printf '%s\t1\n' "${p}c2$s" >>dag/manifest
done
"$week/join" "$kc" /dev/null trees joined dag/manifest dag >gaps
[[ ! -s gaps && $(head -1 joined/1.dag) == f7f5 ]]
printf '%s\t1\n' "$kc" >joined/manifest
for c in verify-dag verify-dag-bits;do
    "$week/$c" joined <joined/manifest >"joined/$c.tsv"
done
cmp joined/verify-dag.tsv joined/verify-dag-bits.tsv
awk -v k="$kc" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' joined/verify-dag.tsv
cat joined/verify-dag.tsv
