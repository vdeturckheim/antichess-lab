#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?week binaries}")
mkdir "$2";cd "$2"
printf '%s\n' x{c2c4,e2e3}{b8c6,c7c5,c7c6,g7g6,g7g5,e7e6,a7a6} >starts
"$w/check" --positions <starts|"$w/expand"|cut -f1|sort >all
test "$(wc -l <all)" = 334
for rank in 0 1 2 3;do
    awk -v r="$rank" '(NR-1)%4==r' all >assigned
    for mode in gpu cpu;do
        if [[ $mode == gpu ]];then
            file="$d/$rank/scores.tsv"
            awk '{print $1,$5}' "$file" |sort >results
            zstd -qdc "$d/$rank/gpu.zst" >trees
        else
            file="$d/$rank/metrics.tsv"
            awk '{print $1,$2}' "$file" |sort >results
            gzip -dc "$d/$rank/proofs.tsv.gz" >trees
        fi
        cut -d' ' -f1 results |cmp - assigned
        "$w/check" <trees >sign
        "$w/bits" <trees|cmp - sign
        awk '$2!=0{print}' results >reported
        awk '{print $1,$2}' sign|sort |cmp - reported
        cat results >>"$mode"
    done
done
awk 'NR==FNR{g[$1]=$2;next}
  {k=substr($1,1,9);n[k]++;c[k]+=($2==1);a[k]+=(g[$1]==1);u[k]+=($2==1||g[$1]==1);
   if($2&&g[$1]&&$2!=g[$1])exit 1}
  END{for(k in n){if(substr(k,1,5)=="xe2e3"&&u[k]==n[k])exit 1
      print k,n[k],c[k],a[k],u[k]}}' gpu cpu|sort >counts
test "$(wc -l <counts)" = 14
cat counts
touch COMPLETE
