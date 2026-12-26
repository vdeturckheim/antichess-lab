#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=build/frontier
r=bench/swiss
tag=$1
case "$tag" in
  c7) runs=(zc7-{1..10} bigc7 nc6-{1..2} white-{1..14} qxc7-{1..9} counter early after ne7-{1..14} dn1 dn2 narrow nking $(seq -f "fn-%g" 1 "${FN_ROUNDS:-6}"));;
  h7) runs=($(seq -f "zh7-%g" 1 "${H7_ROUNDS:-10}") bigh7 bc5-{1..25} bc5-f1 late ra7 bf);;
  *) exit 1;;
esac
{
echo 'run,row,key,result,nodes,expanded,used,generated,hits,search_s,total_s,pn,dn,cut,visits'
for id in "${runs[@]}";do
  awk -F'\t' -v run="$id" '{
    file="build/frontier/"run"/"NR".csv"
    if((getline row <file)!=1)exit 1
    close(file)
    print run","NR","$1","row
  }' "$d/$id/input.tsv"
done
} |gzip -nc >"$r/$tag.csv.gz"
gzip -dc "$r/$tag.csv.gz" |awk -F, 'NR>1{n++;w+=($4=="win");e+=$6;t+=$10}END{printf "%d trials, %d successes, %.0f expanded, %.3f worker seconds\n",n,w,e,t}'
