#!/usr/bin/env bash
# Audit a partial Black strategy. An open edge never supplies a verdict.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
if (($#));then
    bin=$(realpath "$1")
else
    repo=${REPO_ROOT:-$(cd "$p/../../../../../.." && pwd)}
    bin=$tmp
    cc=("${CXX:-g++}" -std=c++23 -O3 -I"$repo")
    "${cc[@]}" "$repo/bench/deterministic/check.cpp" -o "$bin/check"
    "${cc[@]}" "$repo/bench/deterministic/week/shortcut/bits.cpp" -o "$bin/bits"
    "${cc[@]}" "$repo/bench/frontier/expand.cpp" -o "$bin/expand"
fi
(cd "$p";sha256sum --strict --quiet -c SHA256SUMS)
cd "$tmp"
gzip -dc "$p/support.tsv.gz" >support
"$bin/check" <support >array
"$bin/bits" <support |cmp - array
awk 'NF!=3||$2!=1||$3<=0||seen[$1]++{exit 1}{n+=$3}
     END{if(NR!=24||n!=211752)exit 1}' array
cut -f1 array |sort >needed
sort -cu "$p/open.keys"
awk -v root=xc2c4b8c6d1b3 '
    NF!=1 || index($1,root)!=1 || (NR>1&&index($1,prev)==1){exit 1}
    {
        k=prev=$1
        while(k!=root){
            k2=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
            if(index(k2,root)!=1)exit 1
            print k2,k
            k=k2
        }
    }
    END{if(NR!=9)exit 1}
' "$p/open.keys" |sort -u >edges
cut -d' ' -f1 edges |sort -u >parents
"$bin/check" --positions <parents >positions
"$bin/expand" <positions >moves

# Each Black decision picks exactly one move. Every legal White move
# must continue on the path or lead to an independently checked tree.
awk '
    FILENAME=="positions"{side[$1]=$3;next}
    FILENAME=="edges"{n[$1]++;child[$2]=$1;next}
    {
        k=substr($1,1,length($1)-($1~/[1-8]$/?4:5))
        if(!(k in side)||seen[$1]++)exit 1
        if($1 in child){
            if(child[$1]!=k)exit 1
            delete child[$1]
        }else if(side[k]=="w")print $1
    }
    END{
        if(length(child)||length(side)!=length(n))exit 1
        for(k in side)if(side[k]=="b" && n[k]!=1)exit 1
    }
' positions edges moves |sort |cmp - needed
"$bin/check" --positions <"$p/open.keys" >states
# Compare the full FEN including clocks. The distinct histories are kept.
awk -F '\t' '
    NF!=2 || $2!~/ b /{exit 1}
    $2 in rep{print $1,rep[$2] >"alias";next}
    {rep[$2]=$1;print $1}
    END{if(NR!=9||length(rep)!=7)exit 1}
' states >leaders
cmp leaders "$p/leaders"
cmp alias "$p/alias"
echo "24 Black wins, 211752 nodes. Unresolved 2.Qb3 strategy with 9 open histories on 7 boards."
