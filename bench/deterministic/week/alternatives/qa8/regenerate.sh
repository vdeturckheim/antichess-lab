#!/usr/bin/env bash
# Recreate just the selected counter-proofs from an empty book.
set -euo pipefail
export LC_ALL=C OMP_NUM_THREADS=1
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
mkdir "$2"
cd "$2"
cut -f1,2 "$d/jobs.tsv" | sort -u >runs
while read -r name cap; do
    awk -v n="$name" '$1==n{print $3}' "$d/jobs.tsv" >keys
    "$b/survey" fresh.db "$cap" 16 4 1 <keys >>generated 2>>measurements
done <runs
awk '{print $3,$4,$7}' "$d/jobs.tsv" |sort >expected
awk '{print $1,$2,$5}' measurements |sort |cmp - expected
sort generated |gzip -n -9 >proofs.tsv.gz
gzip -dc proofs.tsv.gz |cmp - <(gzip -dc "$d/proofs.tsv.gz")
cut -f1,2 "$d/white.tsv" |sort -u >runs
while read -r name cap; do
    awk -v n="$name" '$1==n{print $3}' "$d/white.tsv" >keys
    "$b/survey" fresh.db "$cap" 16 4 0 <keys >>white 2>>white-results
done <runs
awk '{print $3,$4,$7}' "$d/white.tsv" |sort >expected
awk '{print $1,$2,$5}' white-results |sort |cmp - expected
sort white |cmp - <(gzip -dc "$d/white-proofs.tsv.gz")
bash "$d/verify.sh" "$b" "$PWD/proofs.tsv.gz"
