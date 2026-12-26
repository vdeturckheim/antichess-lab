#!/usr/bin/env bash
set -euo pipefail
d=build/knight
[[ -f "$d/strategy.hpp" ]] || bench/knight/white-dag.sh
sed -e 's/n = b.turn ? Vertex/n = !b.turn ? Vertex/' -e 's/^int main(/int discount_main(/' bench/hard-search/discount.cpp >"$d/reference.hpp"
c++ -O3 -std=c++23 "${ARCH_FLAGS:--mcpu=native}" -I"$d" -Ibench/hard-search bench/knight/harvest.cpp -o "$d/harvest.new"
mv "$d/harvest.new" "$d/harvest"
