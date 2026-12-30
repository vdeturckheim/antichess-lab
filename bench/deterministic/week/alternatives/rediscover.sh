#!/usr/bin/env bash
# The build for this test needs CERT_NODES=2000000.
set -euo pipefail
export LC_ALL=C REPAIR_EXPORT=1
unset PRIOR_GRAPH NOMINATIONS
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
cd "$t"
"$w/book" "$t/empty.db" add </dev/null
cut -f1 "$p/data/B/knight/large.metrics" |"$w/survey" "$t/empty.db" 108000000 16 4 1 >large 2>metrics
cut -f1-5,7- metrics >repeated
cut -f1-5,7- "$p/data/B/knight/large.metrics"|cmp - repeated
sort large >sorted
gzip -dc "$p/data/B/knight/large.gz"|sort|cmp - sorted
"$w/check" <large >signed
"$w/bits" <large |cmp - signed
cat signed
until=$(( $(date +%s)+3600 ))
wave=0
export wave
for cap in 9000000 18000000 36000000;do
    wave=$((wave+1))
    "$w/repair" "$t/empty.db" xc2c4b8c6a2a3 black 22 "$cap" 16 "$until" "$wave" 2>>trace
    cat "$wave/report" >>reports
    export PRIOR_GRAPH=$PWD/$wave/graph
done
cmp reports "$p/a3/rounds.tsv"
cmp trace "$p/a3/trace.tsv"
gzip -dc "$p/a3/proof.gz"|cmp - 3/win.tsv
"$w/check" <3/win.tsv >signed
"$w/bits" <3/win.tsv|cmp - signed
cat signed
echo 'PASS the three strategies reproduced byte for byte'
