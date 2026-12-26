#!/usr/bin/env bash
set -euo pipefail
d=build/knight
c++ -O3 -std=c++23 bench/knight/aliases.cpp -o "$d/aliases"
{
  cat "$d"/{bGraph,kGraph,bBlack}*/list "$d"/cBlack{1,2}/list
  for w in $(seq 1 "$1");do cat "$d/cGraph$w/list";done
  cat "$d"/bGraph*/open
  for w in $(seq 1 "$1");do cat "$d/cGraph$w/open";done
} |sed -E 's/^[0-9]+ //' |LC_ALL=C sort -u |"$d/aliases" >"$d/cshared.tmp"
mv "$d/cshared.tmp" "$d/cshared.alias"
