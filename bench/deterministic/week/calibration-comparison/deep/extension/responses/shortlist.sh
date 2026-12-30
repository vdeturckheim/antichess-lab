#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
awk 'BEGIN{OFS="\t"}
FILENAME==ARGV[1]{hit[$1]=$2; next}
{if($1 in hit)next
 if($7<=0||$8<=0||$9||$13||$7>=1000000000||$8>=1000000000){err[$1]=1;next}
 p[$1,$3]+=log($7/$8)/log(2)/2;n[$1]=$6;cnt[$1]++}
END{for(k in n)if(!err[k]&&cnt[k]==4)print k,n[k],p[k,0],p[k,16],(p[k,0]+p[k,16])/2}' "$1" "$2" \
 |sort -t$'\t' -k1.1,1.9 -k5,5rn -k1,1 |awk '++a[substr($1,1,9)]<=3'
