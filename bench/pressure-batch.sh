#!/usr/bin/env bash
set -eu
dir=build/pressure-study
mkdir -p "$dir"
c++ -O3 -std=c++20 tests/replies.cpp -o "$dir/replies"
/usr/local/cuda/bin/nvcc -O3 -arch=sm_121 -std=c++20 -Xcompiler=-fopenmp,-mcpu=native tests/batch.cu -o "$dir/batch"
export OMP_NUM_THREADS=20
for seed in 91871 28879 64342 99324;do
  "$dir/replies" "$seed" 4 >"$dir/$seed.tsv"
  for budget in 500000 2000000;do
    echo "$seed $budget"
    "$dir/batch" "$budget" 3 cpu unit pressure scoutUnitSkipMin128 negamax128 material128 scoutSkipMin128 scoutMin128 scoutMinMaterial128 scoutPressureSkipMin128 scoutPressureMinMaterial128 <"$dir/$seed.tsv" >"$dir/weighted-$seed-$budget.csv"
  done
done
