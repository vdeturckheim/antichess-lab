#!/usr/bin/env bash
# Invoke from repository root. Requires 23 GB free disk, CUDA and OpenMP.
# Any positional arguments restrict the run to those Atlas class names.
set -euo pipefail
dir=${CLOCK_DIR:-build/clock-study}
src=bench/endgame-study
mkdir -p "$dir"/{tables,results}
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-20}
nvcc=${NVCC:-/usr/local/cuda/bin/nvcc}
flags=(-std=c++20 -O3 -arch="${ARCH:-sm_121}" -Xcompiler=-mcpu=native,-fopenmp)
"$nvcc" "${flags[@]}" src/retrograde.cu -o "$dir/retrograde"
"$nvcc" "${flags[@]}" "$src/clock.cu" -o "$dir/clock"
if (($#==0)); then
  mapfile -t names < <(awk -F, 'NR>1{print $1}' data/pawnless-4.csv | LC_ALL=C sort -u)
  set -- "${names[@]}"
fi
for name in "$@"; do
  hash=$(awk -v file="tables/$name.i16" '$2==file{print $1}' data/pawnless-4-raw.sha256)
  test -n "$hash"
  ranks="$dir/tables/$name.i16"
  csv="$dir/results/$name.csv"
  if [[ ! -e "$ranks" ]]; then
    "$dir/retrograde" census "$dir/tables" "$name" >"$dir/results/$name.raw-log"
  fi
  printf '%s  %s\n' "$hash" "$ranks" | sha256sum --check --status
  if [[ ! -e "$csv" ]]; then
    "$dir/clock" "$dir/tables" "$name" >"$csv.tmp" 2>"$dir/results/$name.log" || {
      cat "$dir/results/$name.log" >&2
      exit 1
    }
    test "$(wc -l <"$csv.tmp")" -eq 401
    mv "$csv.tmp" "$csv"
  fi
  cat "$dir/results/$name.log"
done
awk 'FNR!=1||NR==1' "$dir"/results/*.csv >"$dir/clocks.csv"
