#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
if (($#));then
    bin=$(realpath "$1")
else
    repo=${REPO_ROOT:-$(cd "$p/../../../../.." && pwd)}
    bin=$tmp
    cxx=("${CXX:-g++}" -std=c++23 -O3 -I"$repo")
    "${cxx[@]}" "$repo/bench/deterministic/check.cpp" -o "$bin/check"
    "${cxx[@]}" "$repo/bench/deterministic/week/shortcut/bits.cpp" -o "$bin/bits"
fi
data=${2:-$p/results}
data=$(realpath "$data")
(cd "$p/data";sha256sum -c --strict --quiet SHA256SUMS)
(cd "$data";sha256sum -c --strict --quiet SHA256SUMS)
cd "$tmp"
# Several algorithms can prove the same outcome with different tree sizes.
# Both checkers require distinct keys within one invocation.
gzip -dc "$data/verified.tsv.gz" |awk '{print > ("set." seen[$1]++)}'
: >checked
for file in set.*;do
    "$bin/check" <"$file" >array
    "$bin/bits" <"$file" |cmp - array
    cat array >>checked
done
sort -u checked |cmp - <(cut -f2- "$data/wins.tsv" |sort -u)
awk '$1 in sign && sign[$1]!=$2{exit 1}{sign[$1]=$2; nodes+=$3}
    END{print NR,"proofs,",length(sign),"distinct parents,",nodes,"replay nodes"}' checked
for file in "$p"/data/*.keys;do
    name=$(basename "$file" .keys)
    awk -v c="$name" '{print c,$1}' "$file"
done >cohorts
awk '
    FILENAME==ARGV[1]{legal[$1,$2];size[$1]++;next}
    FILENAME==ARGV[2]{
        split($1,t,"-")
        if(!((t[2],$2) in legal)||seen[$1,$2]++)exit 1
        hit[$1]++;wins[$1]+=($3==1);nodes[$1]+=$4;next
    }
    FNR==1{next}
    {
        split($0,x,",");id=x[1]"-"x[2]"-"x[3]
        if(rows[id]++ || size[x[2]]!=x[4] || x[6]>x[5] ||
           hit[id]+0!=x[14]+0 || wins[id]+0!=x[15]+0 || nodes[id]+0!=x[16]+0)exit 1
    }
    END{for(k in hit)if(!(k in rows))exit 1}
' cohorts "$data/wins.tsv" "$data/metrics.csv"
