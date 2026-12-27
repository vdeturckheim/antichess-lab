#!/usr/bin/env bash
# Run inside a fresh worker with a double or full arena and a 120-row deep file.
set -euo pipefail
export LC_ALL=C OMP_NUM_THREADS=2
id=$1
[[ $(wc -l <deep) == 120 ]]
small=32; large=64
if [[ ${FRONTIER_FULL:-0} == 1 ]];then small=64; large=120;fi
case $id in
  A|D) order="$small $large $large $small";;
  *) order="$large $small $small $large";;
esac
run=0
for rows in $order;do
  d=trial.$run
  mkdir -p "$d/trees"
  split -l "$rows" -d deep "$d/job"
  t=$(date +%s%N)
  for job in "$d"/job??;do
    PROOFS=$PWD/$d/trees SCORES=$PWD/$job.scores ./gpu 15000000 0 material128 <"$job" >"$job.csv"
    tail -1 "$job.csv" >>"$d/results"
  done
  ./lift "$d/trees" "$d/check" deep <deep 2>"$d/replay"
  u=$(date +%s%N)
  test ! -s .frontier/log
  awk '{print $1,$2}' "$d/check/status.tsv" | sort >"$d/signs"
  diff -q trial.0/signs "$d/signs"
  echo "$id,$rows,$run,$(((u-t)/1000)),$(awk '$2!=0{n++}END{print n+0}' "$d/signs"),$(awk -F, '{s+=$7}END{print s}' "$d/results")" | tee -a times
  run=$((run+1))
done
