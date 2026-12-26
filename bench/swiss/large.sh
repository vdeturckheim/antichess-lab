#!/usr/bin/env bash
set -euo pipefail
tag=$1
d=build/frontier
c++ -O3 -std=c++23 -mcpu=native -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE bench/hard-search/discount.cpp -o "$d/freeze"
export COMPACT=$d/freeze TARGET_COLOR=black MOVE_ORDER=9 CLOSED_BITS=22 BLACK_DEPTH=110 DISCOUNT=1
bash bench/frontier/deep.sh "big$tag" 355000000 4 6 0 "bench/swiss/$tag.tsv"
