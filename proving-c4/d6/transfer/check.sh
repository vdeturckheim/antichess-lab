#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")"/../../..
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
d=proving-c4/d6
t=$d/transfer
c++ -std=c++20 -O3 -I. "$t/sweep.cpp" -o "$tmp/sweep"
c++ -std=c++20 -O3 -I. bench/cluster/critical/campaign/audit.cpp -o "$tmp/audit"
gzip -dc "$d"/{A,B,C,D,holes-A,holes-D,na3-e5,a4-bg4,na3-qd7,three-replies}.tsv.gz >"$tmp/sources"
"$tmp/sweep" "$tmp/pairs" "$tmp/reductions" <"$tmp/sources" >"$tmp/new" 2>"$tmp/data"
cmp "$tmp/data" "$t/results.csv"
test ! -s "$tmp/new"
for arm in pairs reductions;do
    gzip -dc "$t/$arm.tsv.gz" |cmp - "$tmp/$arm"
    "$tmp/audit" <"$tmp/$arm" >"$tmp/$arm.rows"
done
awk 'length($1)!=33||seen[$1]++||$2!=1{bad=1}
    {nodes+=$3}END{if(bad||NR!=27||nodes!=80791)exit 1}' "$tmp/pairs.rows"
gzip -dc "$d"/{bishop,b6-deep,queen}.tsv.gz |awk 'NR==FNR{known[$1]=1;next}$1 in known{exit 1}' - "$tmp/pairs.rows"
"$tmp/audit" <"$tmp/sources" |awk 'NR==FNR{old[$1]=$3;next}
    $1!~/b2b3d8d7$|d1a4a7a6$/||$2!=1||old[$1]<=$3||seen[$1]++{bad=1}
    {print $1,old[$1],"->",$3;save+=old[$1]-$3}
    END{if(bad||FNR!=2||save!=645)exit 1}' - "$tmp/reductions.rows"
echo '27 fourth-pair wins, 2 shorter proofs and 0 additional third-reply exclusions'
