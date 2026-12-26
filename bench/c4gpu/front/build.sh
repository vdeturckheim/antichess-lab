#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
mkdir -p build/front
"${NVCC:-nvcc}" -std=c++20 -O3 -arch="${ARCH:-sm_121}" -Xcompiler=-fopenmp,-mcpu=native bench/c4gpu/front/sweep.cu -o build/front/sweep
"${CXX:-c++}" -std=c++23 -O3 bench/c4gpu/front/queue.cpp -o build/front/refine
