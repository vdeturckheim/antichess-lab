#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
for id in A B C D;do
    p=$d/results/$id
    gzip -dc "$p.parents.gz" |"$b/check" --positions >positions
    awk -F'\t' '!a[$2]++{print $1}' positions |cmp - <(gzip -dc "$p.keys.gz")
    gzip -dc "$p.tsv.gz" |"$b/check" >signed
    awk 'FILENAME==ARGV[1]{allowed[$1];next}!($1 in allowed)||$2!=1{exit 1}
        {s+=$3}END{print "checked",FNR,FNR,0,s}' positions signed |cmp - <(tail -1 "$p.log")
    cat signed >>all
done
awk '{keys[$1]++;s+=$3}END{print "paths",NR,"distinct",length(keys),"nodes",s}' all
echo PASS
