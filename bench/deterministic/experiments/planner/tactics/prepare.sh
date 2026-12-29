#!/usr/bin/env bash
# Frozen branches of 3.Qc2 Bb7. Keep descendants of a forced reply
# together so the resident worker can compose the full path upwards.
set -euo pipefail
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
rank=${3:-all}
[[ $rank == all || $rank =~ ^[ABCD]$ ]]
mkdir -- "$2"
cd "$2"
touch MIGRATING
gzip -dc "$here/line.tsv.gz" >sources
"$b/check" <sources >verified
awk '{n+=$3}END{if(NR!=326||n!=271137)exit 1}' verified
cut -f1 "$here/hints.tsv" |"$b/check" --positions |cmp - <(cut -f1,2 "$here/hints.tsv")
awk -F'\t' -v id="$rank" '{
  child=substr($1,126,4)
  owner=(child=="f7g6"?"C":child=="f7g7"?"D":substr("ABCD",1+(NR-1)%4,1))
  if(id=="all" || id==owner)print
}' "$here/hints.tsv" >hints.tsv
cut -f1 hints.tsv >roots
"$b/frontier" roots >targets
# Full histories up to the common position after 6...Bxf3.
awk -F'\t' '{k=$1;while(length(k)>=49){print k;k=substr(k,1,length(k)-(k~/[0-9]$/?4:5))}}' sources hints.tsv |sort -u >parents
"$b/check" --positions <parents >ancestry
cat ancestry targets |sort -u >positions.tsv
"$b/graft" sources positions.tsv >base.tsv
touch followup tried.txt PREPARED
wc -l roots targets positions.tsv base.tsv
