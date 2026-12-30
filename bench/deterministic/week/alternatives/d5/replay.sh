#!/usr/bin/env bash
# Restore the repeated player histories before accepting any signed result.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
src=$p/../d4/data
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
dest=${EXPORT_TSV:-}
if [[ -n $dest && $dest != /* ]];then dest=$PWD/$dest;fi
if (($#));then
    bin=$(realpath "$1")
else
    repo=${REPO_ROOT:-$(cd "$p/../../../../.." && pwd)}
    bin=$tmp
    cc=("${CXX:-g++}" -std=c++23 -O3 -I"$repo")
    "${cc[@]}" "$repo/bench/deterministic/check.cpp" -o "$bin/check"
    "${cc[@]}" "$repo/bench/deterministic/week/shortcut/bits.cpp" -o "$bin/bits"
    "${cc[@]}" "$repo/bench/frontier/expand.cpp" -o "$bin/expand"
fi
(cd "$p/data";sha256sum -c --strict --quiet SHA256SUMS)
cd "$tmp"
awk 'length($1)==97' "$src/open.keys" |sort >targets
gzip -dc "$p/data/white.tsv.gz" |awk -F '\t' '
    NR==FNR{history[NR]=$1;next}
    NF!=2 || substr($1,1,93)!=history[2]{exit 1}
    {
        subpath=substr($1,94)
        for(j in history){
            print history[j] subpath "\t" $2
            # Ra6, Na3 and the exchange on f1 may occur in a different order.
            if(subpath~/^f7f[56]a2a6b7a6b1a3h3f1h1f1/)
                print history[j] "h3f1h1f1" substr(subpath,1,16) substr(subpath,25) "\t" $2
        }
    }' "$src/joins" - |sort >signed

"$bin/check" <signed >array
"$bin/bits" <signed |cmp - array

# These short connecting paths have no promotions. The two replay tools
# above handle every promotion in the actual signed witnesses.
awk '
    NF!=3 || $2!=1 || $3<1 || length($1)<97 ||
    $1!~/^x([a-h][1-8][a-h][1-8])+$/ || seen[$1]++ {exit 1}
    {
        k=$1
        while(length(k)>97){
            parent=substr(k,1,length(k)-4)
            if(!taken[k]++)print parent,k
            k=parent
        }
        roots[k]
    }
    END{for(k in roots)print k >"roots"}
' array >edges
sort roots |cmp - targets
cut -d' ' -f1 edges |sort -u |"$bin/check" --positions >states
"$bin/expand" <states >legal
awk '
    FILENAME=="array"{closed[$1];next}
    FILENAME=="edges"{wanted[$2];n[$1]++;next}
    FILENAME=="states"{
        if(($1 in closed)||($1 in side)||($3=="w" && n[$1]!=1))exit 1
        side[$1]=$3;next
    }
    {
        k=substr($1,1,length($1)-4)
        if(!(k in side)||legal[$1]++)exit 1
        if($1 in wanted){delete wanted[$1];next}
        if(side[k]=="b")print $1
    }
    END{if(length(wanted)||length(side)!=length(n))exit 1}
' array edges states legal |sort >remaining
cmp remaining "$p/data/open.keys"
"$bin/check" --positions <remaining >open
if [[ -n $dest ]];then (set -C; cat signed >"$dest");fi
awk '{n+=$3}END{print NR,"checked histories,",n,"replay nodes"}' array
awk '{f[$2,$3,$4,$5]}END{print NR,"open histories,",length(f),"distinct boards ignoring clocks"}' open
