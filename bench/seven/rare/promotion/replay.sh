#!/usr/bin/env bash
set -euo pipefail
r=bench/seven/rare/promotion
d=build/rare
mkdir -p "$d"
c++ -O3 -std=c++20 bench/seven/certs/check.cpp -o "$d/check"
for type in N B R Q;do
  fen="7R/7R/3R2RR/7R/4R3/8/8/2${type,,}5 w - - 0 1"
  gzip -dc "$r/$type.dag.gz" >"$d/line.dag"
  "$d/check" "$fen" "$d/line.dag" |cmp - "$r/$type.checked"
done
awk '$2=="w" && $1~/k[1-8R]*$/ {print}' bench/seven/rare/draws.fen
