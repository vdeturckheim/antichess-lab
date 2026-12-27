#!/usr/bin/env bash
set -euo pipefail
d=bench/cluster/critical
b=build/frontier
mkdir -p "$b"
cp bench/c4gpu/early/build.sh "$b/"
GENERATE_ONLY=1 bash "$b/build.sh"
g++ -O3 -std=c++20 -DFRONTIER_CLIENT -x c++ "$d/service.hpp" -o "$b/request"
flags=()
if [[ ${FRONTIER_FULL:-0} == 1 ]];then flags+=(-DFRONTIER_FULL)
elif [[ ${FRONTIER_DOUBLE:-0} == 1 ]];then flags+=(-DFRONTIER_DOUBLE);fi
${NVCC:-/usr/local/cuda/bin/nvcc} -std=c++20 -O3 -arch=sm_121 -I"$PWD/tests" -I"$PWD/$d" \
 "${flags[@]}" -DFAST_TICKETS -DLEAF_CACHE -DRESIDENT_CLUSTER -DFRONTIER_SERVICE -DBATCH_PROOF_CAP=131072 \
 -Xcompiler=-mcpu=native,-fopenmp "$b/batch.cu" -o "$b/server"
