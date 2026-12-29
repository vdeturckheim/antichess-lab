#!/usr/bin/env bash
# Run from repository root, staging modified source only in an empty scratch directory.
set -euo pipefail
here=$(realpath "$(dirname "$0")")
out=$(realpath -m "$1")
mkdir -p "$out"
build=$(mktemp -d "$out/build.XXXXXX")
trap 'rm -rf "$build"' EXIT
mkdir "$build/tests"
cp -r src "$build/"
sed -i '/unsigned short count = 0;/a\  unsigned short winner = 0;' "$build/src/tree.hpp"
{
  cat "$here/memo.cuh"
  sed -n '/^template <Backend Policy = Backend::tickets, class Group,/,/^}$/p' src/gpu.cu |
  sed -e 's/^ticketRound(/ticketMemo(/' \
      -e '/unsigned best = cap, choices = 0;/a\
    if (n.winner) {\
      firstBest = n.first + (n.winner & 255u) - 1;\
      choices = n.winner >> 8;\
      best = priority<Policy>(tree[firstBest], depth + parity);\
    } else' \
      -e 's/propagate(tree, parent);/summarize<Policy>(tree, parent, depth + parity);/'
} >"$build/tests/memo.cuh"
grep -q 'ticketMemo(' "$build/tests/memo.cuh"
grep -q 'if (n.winner)' "$build/tests/memo.cuh"
grep -q 'summarize<Policy>' "$build/tests/memo.cuh"
{
  sed '/^\/\/ One indivisible claim/,$d' tests/batch.cu |
    sed -e '/^namespace anti {/a\#include "memo.cuh"' \
        -e '/^    if constexpr (share == 2)/i\
    if constexpr (share == -1)\
      ticketMemo<P>(block, root, tree, s, lookup, pending, blockDim.x, base, 0,\
                    work, leaves, nullptr, limit);\
    else'
  cat "$here/driver.cu"
} > "$build/tests/driver.cu"
grep -q 'ticketMemo<P>' "$build/tests/driver.cu"
nvcc=$(command -v nvcc || echo /usr/local/cuda/bin/nvcc)
"$nvcc" -std=c++20 -O3 -Xcompiler=-mcpu=native -arch=sm_121 -DFAST_TICKETS \
  --resource-usage "$build/tests/driver.cu" -o "$out/device" 2>"$out/resources.log" ||
  { tail -60 "$out/resources.log" >&2; exit 1; }
g++ -I. -std=c++23 -O3 -mcpu=native bench/deterministic/check.cpp -o "$out/check"
