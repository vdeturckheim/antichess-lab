#!/usr/bin/env bash
set -euo pipefail
r=bench/fourpaths
mkdir -p build
c++ -O3 -std=c++23 tests/replay.cpp -o build/replay
for job in open deeper split rescue queen ep puzzle alternatives bishop more capture knight finish rook min pack replay;do
  bash "$r/$job.sh"
done
awk -f "$r/coverage.awk" bench/frontier/results/*/input.tsv bench/frontier/results/*/results.csv "$r/input.tsv" "$r/trials.csv"
