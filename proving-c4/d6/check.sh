#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
repo=$(cd "$(dirname "$0")"/../.. && pwd)
cd "$repo"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
c++ -O3 -std=c++20 -I. bench/cluster/critical/campaign/audit.cpp -o "$tmp/audit"
gzip -dc proving-c4/d6/{A,B,C,D,holes-A,holes-D,na3-e5,a4-bg4}.tsv.gz | "$tmp/audit" >"$tmp/rows"
awk 'NR==FNR{if($1!~/f2f3$/)seed["x"$1]=1;next}
  length($1)!=25 || !(substr($1,1,21) in seed) || seen[$1]++ || $2!=1{bad=1}
  {count[substr($1,18,4)]++;n++;nodes+=$3}
  END{if(bad||n!=99||nodes!=166653)exit 1;for(i in seed)print substr(i,18),count[substr(i,18)]+0}' bench/c4root/d6.tsv "$tmp/rows" |sort
if printf 'xc2c4b7b5c4b5d7d6g2g4a7a6\t{"outcome":"win","children":[]}\n' | "$tmp/audit" 2>/dev/null;then exit 1;fi
echo '99 legal paths, 166653 replay nodes'
gzip -dc proving-c4/d6/b6-deep.tsv.gz | "$tmp/audit" >"$tmp/deep"
awk 'length($1)!=33 || substr($1,26,4)!="b5b6" || seen[$1]++ || $2!=1{bad=1}
     {n++;nodes+=$3} END{if(bad||n!=6||nodes!=49546)exit 1}' "$tmp/deep"
echo '6 separate fourth-reply paths, 49546 replay nodes'
