#!/usr/bin/env bash
set -euo pipefail
mkdir -p build/five
flags=(-O3 -std=c++20 -arch="${ARCH:-sm_121}" -Xcompiler=-fopenmp,-mcpu=native)
for name in "${@:-five}"; do
  "${NVCC:-/usr/local/cuda/bin/nvcc}" "${flags[@]}" "bench/five/$name.cu" -o "build/five/$name"
done
