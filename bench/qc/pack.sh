#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=build/frontier
r=bench/qc
echo 'run,row,key,result,nodes,expanded,used,generated,hits,search_s,total_s,pn,dn,cut,visits' >"$r/trials.csv"
: >"$d/files"
: >"$r/input.tsv"
for run in qc2 qc3 qc4 qc4b qc5 qc6 qc7 qc8;do
 cat "$d/$run/input.tsv" >>"$r/input.tsv"
 awk -F'\t' -v run="$run" '{
  file=run"/"NR
  data="build/frontier/"file".csv"
  if((getline row < data)!=1)exit 1
  close(data)
  print run","NR","$1","row
  if(row~/^win,/)print file".json" >>"build/frontier/files"
  else if(row!~/^unknown,/)exit 1
 }' "$d/$run/input.tsv" >>"$r/trials.csv"
done
tar --mtime=@0 --owner=0 --group=0 --numeric-owner -C "$d" -cf - -T "$PWD/$d/files" |gzip -n >"$r/trees.tar.gz"
