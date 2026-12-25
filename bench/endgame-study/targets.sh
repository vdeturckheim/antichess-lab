#!/usr/bin/env bash
# Use the census output from bench/five/summary.rs. Include every possible
# parent of the four classes with DTM > 100 for the global delay bound.
# DTM >= 96 is needed to test for 95 quiet plies before the first capture.
set -euo pipefail
export LC_ALL=C
d=$1
awk '
  NR==FNR {file=$2;sub(/\.i16$/,"",file);hash[file]=$1;next}
  FNR==1 {next}
  {split($0,c,","); name=c[1]; if(length(hash[name])!=64)exit 1
   rows[name]++; if(c[6]+0>max[name]+0) max[name]=c[6]+0}
  function parent(m, i, child) {
    for(i=1;i<=length(m);i++) {
      child=substr(m,1,i-1) substr(m,i+1)
      if(child~/^(NBKvK|RQKvK|NKKvK|NBQvK)$/)return 1
    }
    return 0
  }
  END{
    n=0
    for (m in rows) {
      if (rows[m]!=2)exit 1
      ++n
      if(max[m]>=96 || parent(m)) print m,hash[m]
    }
    print "#",n
  }' "$d/tables.sha256" "$d/results.csv" | sort
