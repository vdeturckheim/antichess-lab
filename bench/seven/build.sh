#!/usr/bin/env bash
set -euo pipefail
mkdir -p build/seven
"${NVCC:-/usr/local/cuda/bin/nvcc}" -O3 -arch="${ARCH:-sm_121}" -std=c++20 \
 -Xcompiler=-mcpu=native,-fopenmp bench/seven/solve.cu -o build/seven/solve
