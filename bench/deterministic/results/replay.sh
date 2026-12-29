#!/usr/bin/env bash
# Verify archived two- and three-reply evidence, and derive the exact next cohort.
set -euo pipefail
export LC_ALL=C
r=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "${1:?give a deterministic binary directory}")
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
for rank in A B C D;do
    gzip -dc "$r/pairs/$rank.tsv.gz" >"$rank.raw"
    "$b/check" <"$rank.raw" |cmp - <(awk '$2!="unknown"' "$r/pairs/$rank.tsv")
    awk '{p=substr($1,1,29);if($2==1)a[p]++;else if($2==-1)b[p]++;else {k[p]=$1;u[p]++}}
      END{for(p in a)if(!b[p]&&u[p]==1)print k[p]}' "$r/pairs/$rank.tsv" |sort >>next
done
head -2 "$r/singleton.txt" >>next
cmp next "$r/last.txt"
cat ?.raw >all
"$b/check" <all >signs
awk '{s+=$3;n[$2]++}END{if(NR!=63||n[1]!=50||n[-1]!=13||s!=314957)exit 1}' signs
awk '{print substr($1,1,29)}' signs |sort -u >parents
"$b/combine" parents all >composed
"$b/check" <composed |awk '$2!=1{err=1}{s+=$3}END{if(err||NR!=13||s!=179091)exit 1}'
awk '($2!="unknown"||$3!=0){exit 1} {print $1}' "$r"/last/{A,B,C,D}.tsv |sort |cmp - <(sort "$r/last.txt")
gzip -dc "$r"/last/{A,B,C,D}.csv.gz |awk -F, '$1!="key"{n++;s+=$9}END{if(n!=174||s!=15661406386)exit 1}'
echo PASS
