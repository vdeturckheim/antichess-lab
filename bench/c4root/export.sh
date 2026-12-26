#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=build/c4root
r=bench/c4root
dest=$r/${1:-plus}
mkdir -p "$dest"
cp "$d/${1:-plus}/"{verified,best} "$dest/"
i=0
while IFS=$'\t' read -r k fen;do
  i=$((i+1))
  path=$d/${1:-plus}/root-$i.json
  if [[ -s $path ]];then gzip -nc "$path" >"$dest/$k.json.gz";fi
done <"$d/two"
{
echo 'run,row,key,result,nodes,expanded,used,generated,hits,search_s,total_s,pn,dn,cut,visits,imports'
for run in tri quad plus ${EXTRA:-};do
  dir=build/frontier/c4$run
  awk -v run="$run" -v dir="$dir" '{
    f=dir"/"NR".csv"
    if((getline line < f)!=1)exit 1
    close(f)
    n=0;f=dir"/"NR".children"
    while((getline s < f)>0)if(s~/^#imports /){split(s,b," ");n=b[2]}
    close(f)
    print run","NR","$1","line","n
  }' "$dir/input.tsv"
done
} | gzip -nc >"$dest/trials.csv.gz"
gzip -dc "$dest/trials.csv.gz"|awk -F, 'NR>1{if(NF!=16)exit 1;n[$1]++;w[$1]+=($4=="win");e[$1]+=$6;i[$1]+=$16}END{for(r in n)printf "%s %d %d %.0f %.0f\n",r,n[r],w[r],e[r],i[r]}'
