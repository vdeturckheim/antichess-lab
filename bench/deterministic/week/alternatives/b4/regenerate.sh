#!/usr/bin/env bash
# Replay the measured CPU batches with a fresh book. Per-key timers vary.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir "$2"
cd "$2"
cut -f1-4 "$d/trials.tsv" |sort -u >batches
while read -r run cap profile side; do
    awk -v r="$run" '$1==r{print $5}' "$d/trials.tsv" >keys
    "$bin/survey" scratch.db "$cap" "$profile" 4 "$side" <keys >>proofs 2>result
    awk -v k="$run" '{print k"\t"$0}' result >>log
done <batches
# Compare signs and expanded counts. The original timing columns are raw.
awk '{print $1,$5,$6,$9}' "$d/trials.tsv" |sort >expected
awk '{print $1,$2,$3,$6}' log |sort |cmp - expected
sort proofs |gzip -n -9 >proofs.tsv.gz
gzip -dc "$d/proofs.tsv.gz" |cmp - <(gzip -dc proofs.tsv.gz)
bash "$d/verify.sh" "$bin" "$PWD/proofs.tsv.gz"
