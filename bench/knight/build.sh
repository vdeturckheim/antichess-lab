#!/usr/bin/env bash
set -euo pipefail
mkdir -p build/knight
sed 's/^int main(/int discount_main(/' bench/hard-search/discount.cpp >build/knight/reference.hpp
c++ -O3 -std=c++23 "${ARCH_FLAGS:--mcpu=native}" -Ibuild/knight -Ibench/hard-search bench/knight/rank.cpp -o build/knight/rank
