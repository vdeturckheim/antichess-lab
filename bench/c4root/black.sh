#!/usr/bin/env bash
set -euo pipefail
d=build/c4root
mkdir -p "$d"
c++ -std=c++23 -O3 -mcpu=native -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE bench/hard-search/discount.cpp -o "$d/attack"
export COMPACT=$d/attack TARGET_COLOR=black MOVE_ORDER=7 CLOSED_BITS=23 BLACK_DEPTH=100 DISCOUNT=1 REPACK=1
bash bench/frontier/deep.sh c4d6 470000000 4 7 2 bench/c4root/d6.tsv
