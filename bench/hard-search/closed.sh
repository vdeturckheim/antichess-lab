#!/usr/bin/env bash
set -euo pipefail
s=bench/hard-search
mkdir -p build/contest
c++ -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" -DHARD_SEED -DHARD_CLOSED "$s/discount.cpp" -o build/contest/closed
build/contest/closed --test
sed 's@build/graft@build/contest/closed@g' "$s/smoke-pool.sh" | DISCOUNT=1 REPACK=1 CLOSED_BITS=12 bash
