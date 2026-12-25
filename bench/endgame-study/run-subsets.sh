#!/usr/bin/env bash
# Compare every projection from each listed five-man table with Atlas 2.
# Use the same output directory for subsequent calls to resume the audit.
set -euo pipefail
export LC_ALL=C
out=${SUBSET_DIR:-build/clock-subsets}
raw=${CLOCK_DIR:-build/clock-study}/tables
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-20}
mkdir -p "$out"/results build/five
exec 9>build/five/worker.lock
c++ -std=c++20 -O3 -fopenmp bench/endgame-study/subsets.cpp -o "$out/subsets"
# On a busy shared machine, opt into a single low-priority CPU thread.
# Each audit needs one five-piece file plus one four-piece file (<1 GiB).
idle=${SUBSET_BACKGROUND:-0}
shopt -s nullglob
for dir in "$@"; do
  for path in "$dir"/results/*.csv; do
    name=${path##*/}
    name=${name%.csv}
    dst="$out/results/$name.csv"
    [[ -e "$dst" ]] && continue
    if [[ $idle == 1 ]]; then
      until awk '/^MemAvailable:/{ok=$2>45*1024*1024} END{exit !ok}' /proc/meminfo; do sleep 30; done
      OMP_NUM_THREADS=1 nice -n 15 "$out/subsets" "$raw" "$dir/ranks" "$name" >"$dst.tmp"
    else
      flock 9
      "$out/subsets" "$raw" "$dir/ranks" "$name" >"$dst.tmp"
      flock -u 9
    fi
    mv "$dst.tmp" "$dst"
  done
done
awk 'FNR!=1||NR==1' "$out"/results/*.csv >"$out/subsets.csv"
