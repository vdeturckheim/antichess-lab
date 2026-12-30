#!/usr/bin/env bash
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
d=${RECOVERY_DIR:-$p/..}
# Reuse packCut and Export unchanged, excluding the standalone CLI.
awk '/^int main\(int argc/{found=1;exit}{print}END{if(!found)exit 1}' \
    "$d/cut.cu" >"$tmp/split_kernels.cuh"
nvcc=${NVCC:-$(command -v nvcc || echo /usr/local/cuda/bin/nvcc)}
"$nvcc" -std=c++20 -O3 -arch="${ARCH:-sm_121}" -DFAST_TICKETS \
    -I"$tmp" -I"$d" "$p/dispatch.cu" -o "$1"
