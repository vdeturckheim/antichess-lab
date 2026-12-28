#!/usr/bin/env bash
# From a d6-48 directory, compare completed deep batches to the prior 64 waves.
set -euo pipefail
first=$1
count=$2
for ((i=first;i<first+count;i++));do
  [[ -f waves/$i/complete ]] || exit 2
  prior=()
  for ((j=i-4;j>0 && j>=i-64;j-=4));do
    if [[ -f waves/$j/complete ]];then prior+=("waves/$j/deep");fi
  done
  awk -F'\t' -v w="$i" '
    FILENAME!=ARGV[ARGC-1]{a[$2]=1;next}
    NF!=2||seen[$2]++{bad=1}
    {n++;if($2 in a)r++;if(length($1)<=41)near++}
    END{if(bad||!n)exit 1;print w","n","r+0","near+0}' "${prior[@]}" waves/$i/deep
done
