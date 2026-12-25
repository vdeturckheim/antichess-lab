#!/usr/bin/env bash
# Compare like-for-like generation, including independent CPU verification.
set -euo pipefail
d=build/matched
mkdir -p "$d"
exec 9>build/five/worker.lock
flock 9
export OMP_NUM_THREADS=20
g++ -std=c++20 -O3 -mcpu=native -fopenmp bench/five/cpu.cpp -o build/five/cpu
for rep in 1 2 3;do
  order=(cpu bitmap)
  if [[ $rep == 2 ]];then order=(bitmap cpu);fi
  for name in "$@";do
    for mode in "${order[@]}";do
      dest="$d/$name-$rep-$mode"
      if [[ -s $dest.csv ]];then continue;fi
      bin=build/five/cpu
      if [[ "$mode" == bitmap ]];then bin=build/five/graph;fi
      FIVE_MASK=1 /usr/bin/time -f '%e %M' -o "$dest.wall" \
        "$bin" "$name" "$d/rank.i16" >"$dest.tmp" 2>"$dest.log"
      sha256sum "$d/rank.i16"|cut -d' ' -f1 >"$dest.hash"
      cmp "$dest.hash" "build/comparison/$name-five.hash"
      cmp "$dest.tmp" "build/comparison/$name-five.csv"
      mv "$dest.tmp" "$dest.csv"
      rm "$d/rank.i16"
      cat "$dest.log"
    done
  done
done
