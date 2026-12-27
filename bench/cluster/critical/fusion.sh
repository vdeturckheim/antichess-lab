#!/usr/bin/env bash
# Run in an isolated copy of a worker's executables, with a frozen archive.
set -euo pipefail
ulimit -c 0
export OMP_NUM_THREADS=2
arm=$1
for kind in scout deep;do
  budget=1000000 mode=material128
  if [[ $kind == deep ]];then budget=4000000;mode=bands128;fi
  order=(1 4 4 1)
  if [[ $arm == B || $arm == D ]];then order=(4 1 1 4);fi
  for run in 0 1 2 3;do
    scale=${order[run]}
    dir=$kind.$run
    mkdir -p "$dir/trees"
    export PROOFS=$PWD/$dir/trees
    split -l $((120000000*scale/budget)) -d "$kind" "$dir/part"
    while (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)<55000000 ));do sleep 3;done
    start=$(date +%s%N)
    for part in "$dir"/part??;do
      SCORES=$part.scores ./search "$budget" 0 "$mode" <"$part" >"$part.csv"
    done
    gpu=$(date +%s%N)
    ./lift.base "$dir/trees" "$dir/checked" "$kind" <"$kind" 2>"$dir/replay"
    finish=$(date +%s%N)
    awk -F'\t' '{print $1,$2}' "$dir/checked/status.tsv" | LC_ALL=C sort >"$dir/signs"
    cmp "$kind.0/signs" "$dir/signs"
    echo "$arm,$kind,$run,$scale,$(((gpu-start)/1000)),$(((finish-start)/1000)),$(awk '$2!=0{n++}END{print n+0}' "$dir/signs"),$(awk -F, 'FNR>1{x+=$7}END{printf "%.0f",x}' "$dir"/part??.csv)"
  done
done
