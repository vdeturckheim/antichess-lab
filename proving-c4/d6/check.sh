#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
repo=$(cd "$(dirname "$0")"/../.. && pwd)
cd "$repo"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
c++ -O3 -std=c++20 -I. bench/cluster/critical/campaign/audit.cpp -o "$tmp/audit"
gzip -dc proving-c4/d6/{A,B,C,D,holes-A,holes-D}.tsv.gz | "$tmp/audit" >"$tmp/rows"
awk 'NR==FNR{if($1!~/f2f3$/)seed["x"$1]=1;next}
  length($1)!=25 || !(substr($1,1,21) in seed) || seen[$1]++ || $2!=1{bad=1}
  {count[substr($1,18,4)]++;n++;nodes+=$3}
  END{if(bad||n!=97||nodes!=119256)exit 1;for(i in seed)print substr(i,18),count[substr(i,18)]+0}' bench/c4root/d6.tsv "$tmp/rows" |sort
if printf 'xc2c4b7b5c4b5d7d6g2g4a7a6\t{"outcome":"win","children":[]}\n' | "$tmp/audit" 2>/dev/null;then exit 1;fi
echo '97 legal paths, 119256 replay nodes'
