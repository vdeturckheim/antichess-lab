#!/usr/bin/env bash
set -euo pipefail
out=${1:?fresh directory}
mkdir "$out"
src="$PWD/bench/learn-cost/first.csv"
awk -F'\t' '$1=="mustwin"&&!seen[$2]++{print ++n,$2}' proving-c4/rc1/{e5/ba4,h5/rc8,h4}/frontier.tsv >"$out/tasks"
c++ -O3 -std=c++23 -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE bench/hard-search/discount.cpp -o "$out/search"
c++ -O3 -std=c++23 bench/learn-parent/driver.cpp -o "$out/driver"
export TARGET_COLOR=black RESET_LAYER=1 REPACK=1 DAG_ONLY=1 CLOSED_BITS=16
export BLACK_DEPTH=23 DISCOUNT=2
unset POOL
cd "$out"
./driver "$src" <tasks >trials.csv
gzip -n -9 -c wins.txt >wins.txt.gz
