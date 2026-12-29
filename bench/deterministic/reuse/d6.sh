#!/usr/bin/env bash
# Reconstruct the public d6 book and test an immutable 109-reply snapshot.
set -euo pipefail
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../../.." && pwd)
mkdir -- "${1:?supply a new output directory}"
cd "$1"
d="$repo/bench/deterministic"
c="$repo/bench/cluster/critical"
r="$repo/bench/c4root"
sources="$repo/proving-c4/d6"
hunt="$repo/bench/openhunt/results0"
compile(){ "${CXX:-g++}" -O3 -std=c++20 -I"$repo" "$1" -o "$2"; }
compile "$here/graft.cpp" graft
compile "$here/orders.cpp" orders
compile "$here/expand-book.cpp" expand-book
compile "$repo/bench/frontier/expand.cpp" expand
compile "$c/campaign/audit.cpp" audit

# Seed paths and their already verified exclusions.
awk -F'\t' '$1!~/f2f3$/{print "x"$0}' "$r/d6.tsv" >roots
gzip -dc "$sources"/{A,B,C,D,holes-A,holes-D,na3-e5,a4-bg4,na3-qd7,three-replies}.tsv.gz \
  "$c/leverage/round2/proofs.tsv.gz" >book
./expand <roots | awk -F'\t' 'NR==FNR{p[$1]=1;next} !($1 in p)' book - >unresolved
cut -f1 unresolved | sort | diff -u <(sort "$d/d6-open.txt") -
./orders <unresolved >matches
awk -F'\t' '$1!=$2{
  a[$1]=1; if($3)e[$1]=1
  if(substr($2,2,4)!="c2c4"){f[$1]=1;if($3)g[$1]=1}
}END{print "alternate",length(a),"exact",length(e),"different first",length(f),"exact",length(g)}' matches
./expand <unresolved >white4
./expand <white4 >black4
# In this fixed prefix the only possible repetition before move five occurs
# when both sides undo their third moves. Graft also checks every prefix.
cat roots unresolved white4 black4 |
  awk 'function rev(i){return substr($1,i+2,2) substr($1,i,2)}
    length($1)!=33 || substr($1,26,8)!=rev(18) rev(22)' >safe.targets

mkdir archive
(
    cd archive
    tar -xzf "$hunt/proofs.tar.gz"
    awk -F'\t' '$1~/\.json$/{
        k=$4;gsub(/ /,"",k);if((getline json < $1)<=0)exit 1
        close($1);print "x"k"\t"json
    }' "$hunt/certificates.tsv" >../hunt
    ../expand-book <"$hunt/certificates.tsv" >../dags
)
{
    cat book
    printf 'xc2c4b7b5c4b5d7d6f2f3\t'
    gzip -dc "$r/f3.json.gz" | tr -d '\n'
    echo
    gzip -dc "$sources"/{b6-deep,bishop,queen}.tsv.gz \
      "$sources"/transfer/{reductions,pairs}.tsv.gz "$c"/campaign/motifs/{A,B,C,D}/moves.gz
    cat hunt dags
    for file in "$r"/plus/*.json.gz "$r"/later/{nf6,f5}.json.gz;do
        key=$(basename "$file" .json.gz)
        case $key in nf6)key=c2c4b7b5c4b5d7d6d1a4g8f6;; f5)key=c2c4f7f5;;esac
        printf 'x%s\t' "$key"
        gzip -dc "$file" | tr -d '\n'
        echo
    done
} >corpus.tsv
./graft corpus.tsv safe.targets >allhits
./audit <allhits >hitcounts
awk -F'\t' 'NR==FNR{known[$1]=1;next}
  !($1 in known) && $2~/^\{"outcome":"win"/{print}' corpus.tsv allhits >additional.tsv
./audit <additional.tsv
# One White win against each legal Black reply suffices after a chosen White
# move. One missing proof is an opportunity only, regardless of heuristic odds.
awk -F'\t' 'NR==FNR{sign[$1]=$2;next}
  {p=substr($1,1,29);if(sign[$1]!=1){miss[p]++;row[p]=$0}else known[p]++}
  END{for(p in miss)if(miss[p]==1 && known[p])print row[p]}' hitcounts black4 | sort >one-left.tsv
wc -l corpus.tsv safe.targets allhits additional.tsv one-left.tsv
