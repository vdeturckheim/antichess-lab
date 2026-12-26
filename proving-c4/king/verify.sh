#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
s=proving-c4/king
d=build/king
mkdir -p "$d"
"${CXX:-c++}" -O3 -std=c++23 bench/hard-search/check-dag.cpp -o "$d/check"
for f in 7r 6r1;do
  name=h4
  if [[ $f == 6r1 ]];then name=g4;fi
  "$d/check" "K4k1r/7p/8/8/$f/8/8/8 b - - 0 28" "$s/rook-$name.dag"
done | tee "$d/results.csv"
diff -u "$s/results.csv" "$d/results.csv"
