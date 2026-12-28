#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
cd "$d/../../../../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
c++ -std=c++20 -O3 -I. "$d/../audit.cpp" -o "$tmp/audit"
c++ -std=c++20 -O3 -I. "$d/policy.cpp" -o "$tmp/policy"
gzip -dc proving-c4/d6/{A,B,C,D,holes-A,holes-D,na3-e5,a4-bg4,na3-qd7}.tsv.gz |
  "$tmp/policy" test "$d/weights"
gzip -dc "$d"/{A,B,C,D}/outcomes.gz >"$tmp/pairs"
gzip -dc "$d"/{A,B,C,D}/moves.gz >"$tmp/moves"
"$tmp/audit" <"$tmp/moves" >"$tmp/checked"
awk '{if($3==-1)print $2;if($5==-1)print $4}' "$tmp/pairs" |sort >"$tmp/expected"
awk '$2!=-1{exit 1}{print $1}' "$tmp/checked" |sort |diff "$tmp/expected" -
awk -F'\t' '{p=substr($1,1,33)
 if(!seen[p]++)print p"\t{\"outcome\":\"win\",\"children\":[{\"move\":\""substr($1,34)"\",\"proof\":"$2"}]}"}' "$tmp/moves" |
 "$tmp/audit" >"$tmp/verified"
awk 'FILENAME==ARGV[1]{
  if(NF!=5||seen[$1]++||index($2,$1)!=1||index($4,$1)!=1||$2==$4)bad=1
  m+=($3==-1);b+=($5==-1);both+=($3==-1&&$5==-1)
  if($3==-1||$5==-1)want[$1]=1
  n++;next
}
  !($1 in want)||$2!=1||length($1)!=33{bad=1}
  {delete want[$1];total+=$3;v++}
  END{print n,m,b,both,v,total
      if(bad||length(want)||n!=2399||m!=43||b!=20||both!=6||v!=57||total!=316586)exit 1}' "$tmp/pairs" "$tmp/verified"
