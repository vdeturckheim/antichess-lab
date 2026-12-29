#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
repo=$(cd "$(dirname "$0")"/../.. && pwd)
cd "$repo"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
c++ -O3 -std=c++20 -I. bench/cluster/critical/campaign/audit.cpp -o "$tmp/audit"
gzip -dc proving-c4/d6/{A,B,C,D,holes-A,holes-D,na3-e5,a4-bg4,na3-qd7,three-replies}.tsv.gz bench/cluster/critical/leverage/round2/proofs.tsv.gz | "$tmp/audit" >"$tmp/rows"
awk 'NR==FNR{if($1!~/f2f3$/)seed["x"$1]=1;next}
  length($1)!=25 || !(substr($1,1,21) in seed) || seen[$1]++ || $2!=1{bad=1}
  {count[substr($1,18,4)]++;n++;nodes+=$3}
  END{if(bad||n!=110||nodes!=1070337)exit 1;for(i in seed)print substr(i,18),count[substr(i,18)]+0}' bench/c4root/d6.tsv "$tmp/rows" |sort
if printf 'xc2c4b7b5c4b5d7d6g2g4a7a6\t{"outcome":"win","children":[]}\n' | "$tmp/audit" 2>/dev/null;then exit 1;fi
echo '110 legal paths, 1070337 replay nodes'
gzip -dc proving-c4/d6/three-replies.tsv.gz |awk -F'\t' '
  $1=="xc2c4b7b5c4b5d7d6b2b4a7a5"{ep=$2}
  $1=="xc2c4b7b5c4b5d7d6b2b4a7a6"{normal=$2}
  $1=="xc2c4b7b5c4b5d7d6d1a4e8d7"{q=1}
  END{if(NR!=3 || !q || !length(ep) || ep!=normal)exit 1}'
gzip -dc proving-c4/d6/b6-deep.tsv.gz | "$tmp/audit" >"$tmp/deep"
awk 'length($1)!=33 || substr($1,26,4)!="b5b6" || seen[$1]++ || $2!=1{bad=1}
     {n++;nodes+=$3} END{if(bad||n!=6||nodes!=49546)exit 1}' "$tmp/deep"
echo '6 separate fourth-reply paths, 49546 replay nodes'
gzip -dc proving-c4/d6/bishop.tsv.gz | "$tmp/audit" >"$tmp/bishop"
awk -v p=xc2c4b7b5c4b5d7d6a2a4c8d7b5b6d7a4a1a4 '
  $1!=p"c7b6" && !(index($1,p"a7b6a4a8")==1 && length($1)==49){bad=1}
  seen[$1]++ || $2!=1{bad=1}
  {n++;nodes+=$3} END{if(bad||!seen[p"c7b6"]||n!=5||nodes!=9406)exit 1}' "$tmp/bishop"
echo '5 separate Bd7 paths, 9406 replay nodes'
gzip -dc proving-c4/d6/queen.tsv.gz | "$tmp/audit" >"$tmp/queen"
awk '$1!="xc2c4b7b5c4b5d7d6a2a4d8d7d1c2d7b5c2c7b5e2" || $2!=1 || $3!=1487{bad=1}
     END{if(bad||NR!=1)exit 1}' "$tmp/queen"
echo '1 separate Qd7 path, 1487 replay nodes'
