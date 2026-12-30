#!/usr/bin/env bash
# Read deterministic solver fragments from pieces. Each donor starts at the
# ninth Black move. Replay all borrowed certificates under their new keys.
set -euo pipefail
export LC_ALL=C
bin=$1
awk -F'\t' 'FILENAME==ARGV[1]{++n; split($1,t," "); from[n]=t[1]; to[n]=t[2]; next}
    {print;for(i=1;i<=n;i++) if(from[i]!=to[i] && index($1,from[i])==1)
      print to[i] substr($1,length(from[i])+1) "\t" $2}' transport pieces >borrowed
cut -f1 borrowed | awk '{k=$1;while(length(k)>37){
    k=substr(k,1,length(k)-(k~/[1-8]$/?4:5)); print k}}' |sort -u >parents
"$bin/combine" parents borrowed >inferred
awk -F'\t' 'FILENAME==ARGV[1]{want[$1]=1;next}
    $1 in want && (!($1 in best) || length($2)<length(best[$1])){best[$1]=$2}
    END{for(k in best)print k "\t" best[k]}' targets borrowed inferred |sort >derived
cut -f1 derived |cmp - targets
