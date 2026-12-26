#!/bin/bash
# Argument is the 7.b4 sweep directory containing jobs and h3/jobs.
set -euo pipefail
export LC_ALL=C
cd "$1"
pair(){
  awk 'FILENAME ~ /material128/ {
    if(NF!=5||($1 in first))exit 1
    first[$1]=$2" "$3" "$4; status[$1]=$5; next
  }
  { if(NF!=5||!($1 in first)||status[$1]!=0||seen[$1]++)exit 1
    print arm,cap,$1,first[$1],$5
  }' arm="$1" cap="$2" "$3/$2-material128".???.score "$3/$2-negamax128".???.score
}
for n in 600000 2400000 6200000;do pair b4 "$n" jobs;done
for n in 300000 1000000;do pair h3 "$n" h3/jobs;done
