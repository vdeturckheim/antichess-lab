#!/usr/bin/env bash
# Flip both proof-selection quantifiers in the JSON writer. Validation is
# always performed by the untouched independent checker on the real FEN.
set -euo pipefail
mkdir -p build/hunt
sed -e 's/p.side ? 1 : legal(p).count/p.side ? legal(p).count : 1/' \
    -e 's/p.side ? "win" : "loss"/p.side ? "loss" : "win"/' \
    bench/hard-search/paths.cpp |
  c++ -x c++ -Ibench/hard-search -O3 -std=c++23 - -o build/hunt/white
