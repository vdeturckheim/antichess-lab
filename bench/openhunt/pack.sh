#!/usr/bin/env bash
# Run from the project root after the specified waves.
set -euo pipefail
export LC_ALL=C
d=build/hunt
out=$d/$1
shift
mkdir -p "$out"
{
  echo 'wave,id,target,path,status,nodes,expanded,stored,generated,hits,search_s,total_s,pn,dn,exclusions,visits,rss_kib,elapsed_ns'
  for wave in "$@";do
    test -s "$d/$wave/data"
    test "$(wc -l <"$d/$wave/list")" = "$(wc -l <"$d/$wave/data")"
    cat "$d/$wave/data"
  done
} |gzip -n9 >"$out/trials.csv.gz"
gzip -dc "$out/trials.csv.gz" |
  awk -F, '$5~/^(graph|win|loss)$/{
    file=$1"/"$2($5=="graph"?".dag":".json")
    if(!seen[$4]||seen[$4]>$6){
       seen[$4]=$6
       cert[$4]=file"\t"$3"\t"$6"\t"$4
    }
  }END{for(i in cert)print cert[i]}' |sort >"$out/certificates.tsv"
cut -f1 "$out/certificates.tsv" |
  tar --owner=0 --group=0 --numeric-owner --mtime=@0 -C "$d" -cf - -T - |
  gzip -n9 >"$out/proofs.tar.gz"
