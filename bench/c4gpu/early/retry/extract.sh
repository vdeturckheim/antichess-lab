#!/bin/bash
# From the study directory, specify the sweep directory and journal parent.
set -euo pipefail
for arm in b4 h3;do
  base=$1
  if [[ $arm == h3 ]];then base=$1/h3;fi
  awk -F'\t' -v arm="$arm" '
    FILENAME==ARGV[1]{split($0,a," "); if(a[1]==arm&&a[7]!=0)want[a[3]]=a[7];next}
    FILENAME==ARGV[2]{if($1 in want)fen[$1]=$2;next}
    $1 in want {if(!fen[$1])exit 1;print arm"\t"$1"\t"fen[$1]"\t"$2;delete want[$1]}
    END{if(length(want))exit 1}
  ' "${INPUT:-pairs}" "$base/all.tsv" "$2/c4gpu-$arm/certificates.tsv"
done
