#!/usr/bin/env bash
# Merge the full 28.Rg4 reply from direct trees and four independently checked DAGs.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: connect.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER JOIN_REOPEN
here=$(cd "$(dirname "$0")" && pwd)
rd=$(realpath "$here/../../..")
w=$(realpath "$1")
mkdir "$2";cd "$2"
x=$(sed -n '2p' "$rd/../rh4/rooks")h8g8h4g4g8g4
a=${x}a2a4g4a4
k=${x}c3c2h7g5
kids(){ echo "$1" |"$w/check" --positions |"$w/expand" |cut -f1 |sort; }
[[ $(kids "${x%????}") == "$x" ]]
[[ $(kids "$x"|wc -l) == 19 && $(kids "$a"|wc -l) == 17 && $(kids "$k"|wc -l) == 17 ]]
zstd -dc "$rd/proofs.zst" |awk -F '\t' -v a="$a" -v k="$k" -v x="$x" '
    index($1,x)==1 && length($1)==length(x)+4{print;i++}
    index($1,a)==1 && length($1)==length(a)+4{print;j++}
    index($1,k)==1 && length($1)==length(k)+4{print;n++}
    $1==a "c3c2"{
        if(sub(/"h7g5"/,"\"g4a4\"",$2)!=1)exit 1
        print k "a2a4\t" $2;alias++
    }
    END{if(i!=17||j!=15||n!=14||alias!=1)exit 1}' >trees
mkdir inputs
for key in "${a}c1h1" "${a}c1a1a4a1" "${k}c1a1g4e4" "${k}a2a3g5e6";do
    printf '%s\t1\n' "$key" >>inputs/manifest
done
zstd -dc "$here/parent.zst" >inputs/1.dag
zstd -dc "$rd/rook.dag.zst" >inputs/2.dag
zstd -dc "$rd/re4/strategy.zst" >inputs/3.dag
zstd -dc "$rd/rf4/strategy.zst" >inputs/4.dag
"$w/join" "$x" /dev/null trees joined inputs/manifest inputs >gaps
[[ ! -s gaps ]]
printf '%s\t1\n' "$x" >joined/manifest
for t in verify-dag verify-dag-bits;do
    "$w/$t" joined <joined/manifest >"joined/$t.tsv"
done
cmp joined/verify-dag.tsv joined/verify-dag-bits.tsv
awk -v k="$x" '$1!=k||$2!=-1||NF!=6{exit 1}END{if(NR!=1)exit 1}' joined/verify-dag.tsv
cat joined/verify-dag.tsv
