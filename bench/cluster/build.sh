#!/usr/bin/env bash
set -euo pipefail
repo=$PWD
d=$(mktemp -d "$repo/build/warm.XXXXXX")
cp bench/c4gpu/early/build.sh "$d/"
GENERATE_ONLY=1 bash "$d/build.sh"
nvcc=${NVCC:-/usr/local/cuda/bin/nvcc}
flags=(-std=c++20 -O3 -DRESIDENT_CLUSTER -Xcompiler=-mcpu=native,-fopenmp)
"$nvcc" "${flags[@]}" -arch=sm_121 -I"$repo/tests" -DFAST_TICKETS -DBATCH_PROOF_CAP=131072 -c "$d/batch.cu" -o "$d/search.o"
g++ -std=c++20 -O3 -DRESIDENT_CLUSTER -c bench/cluster/pool.cpp -o "$d/pool.o"
"$nvcc" "${flags[@]}" "$d/pool.o" "$d/search.o" -lrdmacm -o "$d/pool"
echo "$d/pool"
