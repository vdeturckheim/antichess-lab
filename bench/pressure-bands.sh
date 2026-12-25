#!/usr/bin/env bash
# Follow-up on the same four samples after the single-position width sweep.
set -euo pipefail
dir=build/pressure-study
/usr/local/cuda/bin/nvcc -O3 -arch=sm_121 -std=c++20 -Xcompiler=-fopenmp,-mcpu=native tests/batch.cu -o "$dir/batch"
export OMP_NUM_THREADS=20
for seed in 91871 28879 64342 99324; do
  echo "$seed"
  "$dir/batch" 2000000 3 cpu pressure bands128 bands256 scoutPressureSkipMin128 scoutPressureMinBands128 <"$dir/$seed.tsv" >"$dir/bands-$seed-2000000.csv"
done
