#!/usr/bin/env bash
set -euo pipefail
src=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=${ROOT:-$(cd "$src/../../.." && pwd)}
out=${1:-build/c4gpu}
mkdir -p "$out"
"${NVCC:-nvcc}" -std=c++20 -O3 -arch="${CUDA_ARCH:-sm_121}" --maxrregcount=80 \
  -I"$root/src" -I"$root/bench/hard-search" "$src/shoot.cu" -o "$out/shoot"
"${CXX:-c++}" -std=c++23 -O3 "$root/bench/hard-search/check-dag.cpp" -o "$out/check"
