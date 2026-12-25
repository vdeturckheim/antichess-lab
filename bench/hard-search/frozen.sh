#!/usr/bin/env bash
set -euo pipefail
s=bench/hard-search
mkdir -p build/contest
c++ -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE "$s/discount.cpp" -o build/contest/frozen
build/contest/frozen --test
sed 's@build/graft@build/contest/frozen@g' "$s/smoke-pool.sh" | DISCOUNT=1 REPACK=1 CLOSED_BITS=12 bash
