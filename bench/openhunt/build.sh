#!/usr/bin/env bash
set -euo pipefail
mkdir -p build/contest
flags=(-std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}")
for tool in paths check-dag join-dag;do
  c++ "${flags[@]}" "bench/hard-search/$tool.cpp" -o "build/$tool"
done
c++ -std=c++23 -O3 tests/replay.cpp -o build/replay
c++ "${flags[@]}" -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE \
  bench/hard-search/discount.cpp -o build/contest/frozen
build/contest/frozen --test
