#!/usr/bin/env bash
set -euo pipefail
dir=build/pressure-study
mkdir -p "$dir"
c++ -std=c++20 -O3 -mcpu=native -fopenmp tests/pressure.cpp -o "$dir/tune"
head -6 tests/ladder.fen >"$dir/ladder.fen"
run() {
  taskset -c 7 "$dir/tune" 6000000 "$@" <"$dir/ladder.fen" |awk '{print NR "," $0}'
}
{
  echo 'position,policy,scale,slack,outcome,ms,expanded,stored,verified'
  run 0 0 0 # original DFPN
  for policy in {0..6}; do
    scales=(2 4 6 8 10)
    if ((policy < 3)); then scales=(1 2 4 8 16); fi
    for scale in "${scales[@]}"; do
      for slack in 0 2; do run "$scale" "$slack" "$policy"; done
    done
  done
} >"$dir/tuning.csv"
