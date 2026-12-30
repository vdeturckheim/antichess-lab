#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
unset DISCOUNT ORDER_MOVE
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
export w
mkdir jobs
awk '{print NR,$0}' "$d/targets" |xargs -P"${JOBS:-2}" -n5 bash -ec '
    "$w/jobs/split" "$2" white "$3" "$4" "$5" 8 "jobs/$1.open" >"jobs/$1.tsv" 2>"jobs/$1.csv"' _
for i in $(seq 1 "$(wc -l <"$d/targets")");do
    cat "jobs/$i.tsv"
done |"$w/book" strategy.db add
gzip -dc "$d/layout.gz" >paths
# The graph has histories and visit counts only. A zero-step run can
# reconstruct a strategy solely when it can replay all necessary pieces.
PRIOR_GRAPH=paths "$w/repair" strategy.db xc2c4b7b5c4b5d7d6a2a3a7a6 white 0 1 16 4102444800 result
gzip -dc "$d/short.tsv.gz" |cmp - result/win.tsv
sed -e 'h;s/^xc2c4b7b5c4b5d7d6a2a3a7a6/xc2c4b7b5c4b5d7d6a2a3a7a5/;p;g' result/win.tsv >both
for verifier in check bits;do
    "$w/$verifier" <both |cmp - "$d/pair"
done
cat "$d/pair"
awk -F, '{n+=$2;t+=$6}END{print NR,"jobs",n,"expansions",t,"summed seconds"}' jobs/*.csv
