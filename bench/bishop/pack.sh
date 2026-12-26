#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
export LC_ALL=C
{
  echo 'wave,id,target,path,status,nodes,expanded,stored,generated,hits,search_s,total_s,pn,dn,exclusions,visits,rss_kib,elapsed_ns'
  for n in {1..12} 14 15 {17..25} {27..30} 32 33 {36..46};do
    dir=$d/b$n
    test "$(wc -l <"$dir/list")" = "$(wc -l <"$dir/data")" || exit 1
    cat "$dir/data"
  done
} | gzip -n9 >"$s/trials.csv.gz"
gzip -dc "$s/trials.csv.gz" |awk -F, '$5=="whitegraph"{
  if (!best[$4]||best[$4]>$6){
    best[$4]=$6
    row[$4]=$1"/"$2".dag\t"$6"\t"$4
  }
} END{for(k in row)print row[k]}' |sort >"$s/certificates.tsv"
cut -f1 "$s/certificates.tsv" |tar --owner=0 --group=0 --numeric-owner --mtime=@0 -C "$d" -cf - -T -|gzip -n9 >"$s/proofs.tar.gz"
