#!/usr/bin/env bash
# Run from the repository root on the GX10 with an idle GPU.
set -eu
mkdir -p build/open
c++ -O3 -std=c++20 tests/replies.cpp -o build/replies
build/replies >build/open/replies.tsv
/usr/local/cuda/bin/nvcc -O3 -arch=sm_121 -std=c++20 -Xcompiler=-fopenmp,-mcpu=native tests/batch.cu -o build/batch
export OMP_NUM_THREADS=20
for n in 100000 500000 1000000 2000000; do
    build/batch "$n" 3 cpu negamax128 counter128 shared128 even128 odd128 \
        <build/open/replies.tsv >"build/open/batch$n.csv"
done
awk 'FNR>1 || NR==1' build/open/batch{100000,500000,1000000,2000000}.csv
OMP_NUM_THREADS=20 build/batch 2000000 1 cpu negamax128 directnegamax128 even128 directeven128 odd128 directodd128 <build/open/replies.tsv >build/open/mapped.csv
OMP_NUM_THREADS=20 build/batch 2000000 3 cpu negamax128 managednegamax128 compactnegamax128 even128 managedeven128 compacteven128 <build/open/replies.tsv >build/open/unified.csv
