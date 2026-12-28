#!/usr/bin/env bash
# From rank 0 d6-48, with the same leaf index and deadline as watch.sh.
set -euo pipefail
umask 077
export OMP_NUM_THREADS=2 LC_ALL=C
mkdir "$1"
cd "$1"
for f in server request gpu cold plain search.db .frontier;do ln -s "../$f" .;done
mkdir results
prefix=xc2c4b7b5c4b5d7d6a2a4d8d7d1c2d7b5
awk -F'\t' -v k="$prefix" 'index($1,k)==1 && !$2 && length($1)==41{print $1"\t"$7}' ../latest.tsv >targets
[[ -s targets ]]
cp targets batch
for mode in counter128 bands128 material128 negamax128;do
  [[ -s batch ]] || break
  (( $(wc -l <batch)<=15 ))
  while (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)<46000000 ));do
    (( $(date +%s)<UNTIL )) || break 2
    sleep 3
  done
  (( $(date +%s)<UNTIL )) || break
  PROOFS=$PWD/results SCORES=$PWD/$mode.score ./gpu 120000000 0 "$mode" <batch >"$mode.csv"
  tail -1 "$mode.csv" | tee -a measurements
  awk 'FILENAME==ARGV[1]{if(!$5)a[$1]=1;next}$1 in a' "$mode.score" batch >next
  mv next batch
done
{
  if [[ -s results/certificates.tsv ]];then cat results/certificates.tsv;fi
  for f in results/*.json;do
    [[ -s $f ]] || continue
    k=${f##*/}
    printf '%s\t' "${k%.json}"
    tr -d '\n' <"$f"
    echo
  done
} >wins
if [[ -s wins ]];then
  ../audit <wins >checked
  diff -u <(awk '$5{print $1,$5}' *.score|sort) <(awk '{print $1,$2}' checked|sort)
  cat checked
fi
